# Account

Anybody builds in the studio with no account (trystudio, 2026-12-09); an
account, an email address and a code sent to it, is asked for in place by the
acts that need one (publishing, Build together, Ask the builders, the
connector, keeping models on every device). A Claude connector belongs to the
account that switched it on.

<!-- covers: ui:sign-in screen, cli:made with probe, lib:account session, ui:account panel, api:POST /api/otp, api:GET /api/admin, ui:admin page, lib:the console's reads and audit, lib:the console's switches, lib:the console's part B reads, api:Resend's word on each mail, ui:the console's plans and revenue, ui:the console's mail, ui:the console's connector, ui:the console's site, cli:sign a machine in, cli:account browser flow, api:Claude's OAuth sign-in, ui:connect Claude sign-in page, cli:oauth probe, cli:connect Claude browser flow, ui:review sign-in page, cli:review sign-in flow, cli:ChatGPT connector flow, cli:every assistant's sign-in, ui:share panel, api:POST /api/account?op=age, api:POST /api/orangecheck, api:POST /api/account?op=claim, ui:claim your orangecheck account, ui:sign in with orangecheck, ui:sign in with google, ui:sign in with github, ui:how you sign in, ui:the console's sign-in switches, api:GET /auth/google, api:GET /auth/github, api:POST /api/otp?op=way_take, api:POST /api/otp?op=way_bind, api:GET /api/otp?op=ways, cli:ways check, cli:ways browser flow, cli:ways app probe, cli:orangecheck check, cli:orangecheck counts check, cli:orangecheck browser flow, ui:sign in with orangecheck on the desktop, cli:orangecheck desktop flow, cli:orangecheck desktop probe, cli:orangecheck listener probe, cli:orangecheck window answered, cli:signup check, api:GET /api/otp/canary, cli:canary check, ui:the console's moderation, ui:the console's challenges, ui:the console's data, ui:the console's switches section, lib:the console's part C, lib:an account's deletion, cli:deployment variables written down, ui:setting the weekly quick build, ui:the quick build in the studio, cli:prompt probe, ui:the month's challenge in the studio, ui:Enter from Share, cli:challenge line probe, cli:challenge rules probe, cli:sharesimple probe, cli:sharesimple browser flow, cli:sharer probe -->

## Sub-features

- `the studio for anybody` (trystudio, 2026-12-09; growth1's PLAN § 1): no
  sign-in screen at the studio's door. A stranger's first visit is Welcome and
  the guided first build signed out (`Main._start_wanted` no longer needs a
  sign-in; `_maybe_start` waits only on `Account.known()`), parts go down, Save
  keeps the model on the device, and a copy asked by a link (`/app?copy=`,
  Remix, Open in the studio) is made at once for a guest (`_maybe_copy` waits
  on `known()`, AskedCopy's person "here"; signed in after, the same link opens
  that copy, `Main._made_here`). The site no longer asks before `/app?copy=`
  (web/follow.js). The account is asked in place by **one door**,
  `Account.ask(purpose, gives)` / `Account.ask_for(act)` (`Account.DOORS`:
  account, keep, publish, together, join, ask, connector), answered by
  Main's `SignInGate` in its purpose mode (`steps_owed` keeps the age question
  and the beta's welcome coming for a sign-in made anywhere): Share's Sign in
  to publish and Ask in Talk (`SharePanel._door`), Build together's Start and
  Join (`TogetherDialog._door`), a `?together=` link opened signed out
  (`_maybe_join_together`), the connector's switch (`ConnectorForm`),
  Account on the bar signed out, on a tablet and a phone the top bar's quiet
  Sign in (`PhoneShell.show_sign_in`, control `phone_sign_in`, its word
  giving way to its picture where the bar is short) and More's Account tile,
  and a comment sent in a shared model's viewer (`Main._comment_door`, the
  visitor's own account, its own screen). A guest (`Main._guest`) is never
  shown the storage warning (StorageOffer, signed in only): their first
  save's one line is it, with Download a copy (`Notices.post`'s second,
  quieter action, `notice_also_keep_offer`) once the browser has refused to
  keep the models (`Main._post_keep_offer`). A guest's first save offers the account once,
  in the bell (`Main._offer_keep`, notice `keep_offer`, pref `keep_offered`),
  never Share it, which needs an account; signed in, the offer goes and
  CloudModels sends what was saved here as new. The page is told
  `brickworksAccount.asked` (the door's title, "" while down). Counted:
  `studio.guest_part`, `studio.guest_kept` (web/tally.js, api/_loop.js).
  Proof: `trystudio_probe` (windowed, pictures at 1280/390 dark/light:
  Welcome signed out, the save offer, Share's door, File › Open after sign-in,
  Account's door), `gate_probe` (offline door, Not now, let in),
  `firstminute_probe` (a guest's copy), `account_flow.mjs` (Account is the
  door), `age_flow.mjs`, `share_flow.mjs`, `versions_flow.mjs`,
  `firstminute_flow.mjs` (no ask on the page or in the studio).
- `sign-in screen` (`src/ui/sign_in_gate.gd`, with `src/ui/sign_in_form.gd`):
  over the whole window and every dialog (its own canvas layer,
  `BwTheme.GATE_LAYER`), the builder dimmed behind, while an act asks for the
  account (above) or a sign-in's steps are owed.
  Drawn by the system's theme of the moment (polish6): the gate takes
  `BwTheme.surface_theme()` and follows a turn (`BwTheme.FOLLOWS`, `retheme`),
  its card the theme's `Dialog` over the `Scrim`, the Brickworks cube
  (`ModelBar.MARK`) beside the name, one short paragraph over the address and
  Email me a code the `PrimaryButton`; `polish6_probe --signin` checks the card
  is light in light and the mark is there, with pictures in both themes.
  **Not up at all for a returning visitor** (2026-10-25, walk256's A17: about
  18 s on "Signing you in…" at every web load): a session kept on the device,
  with whose it is, lets them in at once, their model in front of them, and is
  renewed behind it (`Account.renewing`); the screen comes up only if Supabase
  refuses it. "Signing you in…" while the deployment is still asked where to
  sign in (nothing kept), and for `/api/account` just after a code; the address-then-code form
  when signed out (with "Your sign-in has ended" when a session ended rather
  than being ended); "Cannot reach Brickworks to sign in" with Try again when
  there is nowhere to sign in. It takes every click and unhandled key, and
  `Main._steer_from_keys` stops while it is up. On the web, while it is up
  `window.brickworksControls` names only its own controls (`signin_email`,
  `signin_send`, `signin_code`, `signin_go`, `signin_retry`), and
  `window.brickworksAccount` says `{state, email, offline, renewing, gated}`.
  The code is typed one digit to a box (`src/ui/code_boxes.gd` `CodeBoxes`,
  signinux 2026-11-14), as many as `/api/otp` answers in `digits`
  (`Account.code_digits`, eight): `signin_code` is the first box (a flow
  clicks it and types the whole code), `signin_code_row` the row; the last
  digit in signs in by itself (the one that fills the row, or one typed into
  its last box; one changed mid-row waits), a wrong code
  (`Account.WRONG_CODE`) shakes and empties the row, a limit keeps the
  digits. A paste or fill is read by one rule, the site's too
  (`CodeBoxes.read_code`, `web/code-boxes.js` `readCode`, sifix
  2026-11-15): an exact run of eight digits, one space or dash inside, the
  email's words around it or not, is sent; anything else ("123456789") is
  laid from the first box and waits. Four codes asked for an address in 15
  minutes lock it, and `/api/otp`'s 429 carries `retry_at`, said "Try again
  after 14:32" by the person's clock (`Account.local_clock`). Email me a code, "or" and Sign
  in with orangecheck are each 44 px and the form's width; on the desktop
  the orangecheck wait has Cancel (`Account.cancel_orangecheck`). Probe:
  `code_boxes_probe` (windowed: type, Backspace, arrows, Ctrl+V paste,
  a whole code in one box, wrong, limit, the last digit) and `sirev_boxes`
  (headless: the paste rule's texts by both ways in, the last digit in);
  the site's dialog, the connector's page and Settings take the same row
  from `web/code-boxes.js`, each refusing a code short of digits with
  "Enter all 8 digits of the code." (`complete()`) (`signin_flow.mjs`,
  `sirev_standin.mjs`; `tests/test_otp_retry.py` for `retry_at`).
  **Not shown** when nobody is in front of the window (`Main._gate_wanted`): a
  probe (`--script`), a headless run, or a command line that renders, exports
  or designs and quits (`--shot --booklet --out --ask --ask-claude-code --bench
  --stress --autobuild --showcase --about`). `--mcp` in a window does show it:
  that is somebody's session. Nor when the deployment answers `enabled: false`
  (a local `serve.py`, somebody's own copy): there is nothing to sign in to. A
  probe about the screen sets `gate_for_probe` on the scene.
  Its line about what an account is (`SignInGate.keeps_words`, 2026-10-24,
  walk239's A12) follows `CloudModels.standing` in every state it is shown
  in: "saved on this device and kept with your account, so they open
  wherever you sign in", and "not with your account" only on a deployment
  that keeps none (`none`); it said "not with your account" to somebody whose
  account had their model. The site's FAQ ("Where are my models saved?") and
  privacy page ("Your models") say the same since. Probe: `gate_line_probe`
  (four states of the screen by six standings; red on the base).
- `account session` (`src/account/account.gd`): `request_code` posts
  `/api/otp`; `verify_code` redeems with Supabase directly (`/auth/v1/verify`,
  type `email`); `sign_out` revokes this session only (`/logout?scope=local`)
  and forgets it whatever Supabase said. Only the refresh token is kept, with
  the address, the account id and where to redeem it: in `localStorage`
  (`brickworks.session`) on the web, so a reload has it at once; in
  `user://session.json` on the desktop. A start renews it, signed in from
  what was kept while it does (`renewing`, 2026-10-25): `access_token()` and
  `sign_out()` wait for the renewal's answer, so only what needs the account
  waits, and says so where it waits (`Account.waiting_words`: Account's line,
  Share's status before Publish, the connector's state line: "Signing you in…
  … once that is done"). Supabase refusing
  (4xx) signs out with a reason; Supabase unreachable keeps the person signed
  in from what was kept (`offline`) — **the desktop works offline once signed
  in**. Renewal re-reads the kept token first, because another tab or window
  on the device may have renewed it. `keeps = false` for a run nobody is at
  (`Main` sets it from `_gate_wanted`): it starts signed out and never touches
  the person's session. Where to sign in comes from `Deployment`
  (`accounts_url`, `accounts_key`, from `/api/account`), and where the parts
  the build does not ship live (`parts_url`). An ask that goes unanswered in a
  way that may pass (a timeout, a cut connection, a 5xx) is asked again after
  2, 6 and 12 s before `settled`: asked once until 2026-10-20, a phone whose
  start-up outlasted the 20 s timeout fetched no such part all visit
  (`fetch_retry_probe`'s last part).
- `account panel` (`src/ui/account_panel.gd`): Account on the toolbar.
  **Account wears the builder's own face** (avatar, 12-07): their picture or
  minifigure, round, the button's size (BwFace, docs/APP_DESIGN_SYSTEM.md
  "Faces"), their letter on their colour while it comes; the person signed
  out. Who it is comes with the feed's count (`AccountPanel.person`,
  `person_told`, feedCount's `me`), is kept for the next start (ShellPrefs
  `account_face`; the site's `brickworks.me` in a browser) and emptied at
  sign-out; More's Account row wears it on a phone. Checked by
  `tools/probe.sh avatar_probe --checks` (and `--checks --phone`), pictured by
  `PROBE_SIZE=1440x900 tools/probe.sh avatar_probe --pictures=DIR`; in the
  web build by `tools/web/app_face_flow.mjs --url=<local export>/index.html`
  (with .env sourced), which answers who the test account is and the real
  minifigure's JPEG in the page.
  "Signed in as …", whether it was confirmed or is the offline one, what the
  account holds, Sign out (which switches the tab's connector off first;
  Claude stays connected to the account), and for the owner on the web a link
  to the admin page. Its tooltip on the bar names the address. A **Claude**
  section (since 2026-10-11): which of Claude's apps are connected, since when
  and last used (`AccountPanel.when`: "today at 14:05", "11 Oct"), one line an
  app, never repeated (`AccountPanel.connection_lines`, reds6 12-22: a grant
  carries no device, so an app's several fold to "Claude, 3 connections, last
  used today at 14:05", or "none used yet"; one connection reads "Claude,
  connected …, last used …"), with
  **Disconnect Claude** (`account_disconnect_claude`), which ends every
  connection at once; or "Not connected" and Connect Claude
  (`account_connect_claude`). Asked again each time the panel opens. Its lines
  checked, in English and German, by `tools/probe.sh account_lines_probe
  --pictures=DIR` (1280x720 window).
- `POST /api/otp` (`api/otp.js`): rate limited in Postgres
  (`may_ask_for_code`: 4 per address and 20 per network address in 15 minutes,
  failing closed — 503 if the limiter cannot be asked, 429 if refused). Mints
  the code with Supabase's admin `generate_link` (sends nothing) and delivers
  it through Resend from `EMAIL_FROM`; on Resend's 403 "not verified" it sends
  from `EMAIL_FROM_FALLBACK` and logs that it did. Never says whether an
  address has an account; does say when the email could not be sent (502,
  "We could not send the email just now. Try again in a minute.", which the
  page's dialog and the studio's SignInForm show in the person's language,
  on the address step, never the code's boxes).
- `every mail through Resend` (`api/_mail.js` `sendMail`, mailcause
  2026-12-17): the one call every sender makes (sign-in codes, the beta's,
  feedback answers, welcome notes, owner notifications, report and comment
  digests, sign-in notices, the canary's alarm, announcements, link watch).
  Sent is Resend's 2xx and nothing else; a failure is one log line `mail
  <what>: not sent: <why>`, why being `Resend <status> <name>: <message>`,
  `unreached: fetch failed (<cause code and message>)` or `unanswered: no
  answer from Resend in N s`. A 429 of the per-second limit (not a quota) is
  asked once more 1.1 s on (a batch never). Check: `python3 tools/minitest.py
  tests/test_mail_cause.py` (captured answers: a refused connection with its
  cause, 429, 422, 500, the sign-in path, the welcome note);
  `heavy node tools/web/mail_fail_flow.mjs --out=DIR` (the page at 1440 and
  390 in en/de/fr/es against `tools/web/mail_fail_stand_in.mjs`: the real
  `api/otp.js`, Resend failing); `tools/probe.sh mail_fail_probe` (the
  studio's SignInForm and Account, the same stand-in, 1440x900 and 390x844,
  four languages, pictures in shots/mail_fail/).
- `GET /api/account` with `Authorization: Bearer`: also `signed_in`, `email`,
  `master` (cache `private, no-store`), and `age: {ask, over_13}` once
  `supabase/trust.sql` is applied (left out before, and when the database
  cannot be asked). Without: the public answer (`enabled`, `url`, `key`,
  `parts_url`, `assistant`), cacheable.
- `POST /api/account?op=age` (2026-10-18, Bearer, `{month, year}`): the age
  question's answer. 422 for a month or year that is not one (or not come
  yet), 503 before trust.sql; otherwise `{age}`. Turned into 13-or-over in
  `api/_trust.js` (a birthday this month counts as had) and let go: only
  `profiles.over_13` and `age_asked_at` are kept, never the date. An answer
  stands — a second try returns the first. Accounts are for 13 and over
  (2026-11-03): an answer under 13, or `{again: true}` from a browser told
  before, deletes the account at once (`erase`, as Delete account, then the
  address's `otp_requests` rows) and answers 403 `{error: TOO_YOUNG,
  deleted: true}`; the owner's account 403 `deleted: false`. See
  [web](web.md) for the old rows' refusals.
- `GET` and `POST /api/account?op=theme` (2026-10-22, Bearer): the site's
  theme on the account (`profiles.theme`, `supabase/theme.sql`). GET
  `{theme: system|light|dark, chosen, ready}`; POST `{theme}` answers
  `{theme, kept}`, 422 for anything else. Before theme.sql (PostgREST 400
  for the column) GET says `system`, `ready: false`, and POST `kept: false`:
  never an error. See [web](web.md) "theme choice".
- `GET` and `POST /api/account?op=keys` (2026-10-30, Bearer): the app's keys
  on the account (`profiles.keys`, `supabase/keymap.sql`), so a new browser has
  a person's preset and the keys they set once they sign in
  (`src/account/keymap_sync.gd`; the newer `at` of device and account wins).
  GET `{keys: {preset, own, at} | null, ready}`; POST `{preset, own, at}`
  answers `{keys, kept}`, 422 with words for another preset, a name that is no
  command's, a key that is not a whole number, no time or over 400 keys. Before
  keymap.sql GET says `null, ready: false` and POST `kept: false`.
  `tests/test_account_keys.py` runs the handler under node against the
  stand-in Supabase. See [view](view.md) "keys of one's own".
- `the age question in the sign-in screen` (`src/ui/sign_in_gate.gd`,
  `Account.age_ask`, `over_13`, `asking_who`, `answer_age`): after a code is
  typed the screen stays up ("Signing you in…") for `/api/account`; a start
  with a kept session lets them in at once and puts the screen back up only
  to ask (an account from before the question, once). When it says
  `ask`, "One question first: When were you born?", twelve month buttons
  (`age_month_1`…`12`), the year (`age_year`), Carry on (`age_go`), and "The
  date itself is not kept." The site's own dialog (web/account.js) asks it
  with two dropdowns side by side, Month by name and Year newest first,
  drawn as its text boxes are. Under 13 the account is gone: the screen is
  back at the way in, titled "Accounts are for 13 and over", with the
  server's words, "The account is deleted, with your email address. The
  date was never kept." and the line for a parent; `user://age_refused`
  (localStorage `brickworks.age_refused` on the web) holds "1", so it says
  so at once from then on, and an account new there is not asked but
  deleted (`Account.refused`, `refused_now`, `_refuse_again`).
  `window.brickworksAccount` adds `age_ask`, `over_13`, `refused` and
  `refused_now`. Not asked offline or by a deployment that does not say
  `ask`. `gate_probe` drives the refusal offline; `age_flow.mjs` on a
  deployment.
  **The act that asked waits for the whole account** (uxfixN, 12-10, uxaudit7
  #1): `Account.wholly_in()` is signed in with nothing of signing up owed
  (`asking_who`, `age_ask`, `beta_welcome`); `Account.ask` answers at once
  only then, and the door lets the act go on only then. `_signed_in_with` sets
  `asking_who` before it says SIGNED_IN (said first, Share's Publish came back
  over a new account's age question), and `boot` holds who it is while an act
  waits (`_look_elsewhere`). Share's, Build together's and the comment doors
  (`SharePanel._door`, `TogetherDialog._door`, `Main._comment_door`) and a
  `?together=` join (`_maybe_join_together`) wait on `wholly_in` too. The
  sign-in screens are on a layer of their own over every dialog
  (`BwTheme.GATE_LAYER`, `Main._over_dialogs`), and Tab and F6 go into the
  one drawn on top (`FocusGuard._showing_over` / `FocusGuard.top_over`:
  highest canvas layer, then tree order). The screen takes the keys as it
  shows, not once at the start (`SignInGate._follow`: the form's field at a
  desk; on a phone only what lies under it lets go, no keyboard unasked); a
  BwDialog under it neither takes the keys nor answers Escape
  (`BwDialog._on_top`), so an invite link's door over the first visit's
  Welcome keeps Tab, Shift+Tab and F6 (`doorfocus_probe`, reds8's follow-up).
  Sign in with orangecheck, Google and GitHub are the theme's
  `SecondaryButton`, their inset faces taken afresh from the theme at each
  turn (`SignInForm._inset_marks`: a dark face was kept under light words).
  Proof: `firstshare_probe` (windowed; a stand-in deployment and Supabase on
  127.0.0.1:9264+; Share > Sign in to publish > the code > the age question
  with Share away, a dialog opened under the door, Tab into the door, the
  answer, Share back with Publish, published; orangecheck's words at 4.5:1 or
  more in dark and light; pictures `--pictures=DIR` at 1440 dark, 390 light).
- `GET /api/admin` (`api/admin.js`): MASTER_EMAIL only (404 for everyone
  else signed in, 401 signed out): accounts from Supabase's admin API with
  joined and last sign-in, connectors per owner from `relay_tabs`, whether
  codes are going out under the borrowed sender, and `gallery`: every listed,
  published model (id, name, credit, parts, when listed, its account's
  address). Its one write (2026-10-13): `POST ?op=unlist&id=` takes a model
  out of the gallery and bars it (`listed` off, `barred` on; 404 for no such
  link, 400 for no id) — its link goes on working, and its owner cannot list
  it again ([web](web.md)). Since the directory's moderation (2026-10-13,
  `supabase/moderation.sql`): unlist also keeps the file's fingerprint
  (`barred_models`, `modelHash`), so the same model listed again at any link,
  by anybody, is refused 409, and settles its reports; `POST ?op=bar&id=`
  (a model's account) or `&account=` takes an account out whole
  (`barred_accounts`, its listed models unlisted and barred with their files,
  its profile and public lists gone, its reports settled, anything it lists
  refused 409); `?op=unbar&account=` lets it list again; `?op=dismiss&report=`
  lets a report go. The GET also answers `reports` (open, newest first, each
  with what it is about, its reason, note and contact, and the model's
  account's address; never who reported) and `barred` (account, when, why,
  address).
- `admin page` (`web/admin.html`, `web/admin.js` the shell, `web/admin-kit.js`
  what its parts share, `web/admin-gallery.js`, `web/admin-beta.js`,
  `web/admin-feedback.js`; console1, 2026-11-12, designed in docs/ADMIN.md):
  the owner's console, one page for all of the site. Uses the app's session in
  that browser (renews it and puts the renewed one back), so there is one
  sign-in, in the app; signed out it says so, anybody else "This account
  cannot see this page." Text only, never markup, for addresses people typed
  and names they chose. A side list of sections, each its own address:
  Overview (`#overview`: what needs you with links, how things stand, the
  switches with the build, the latest acts), People (`#people`: every
  account, searched, filtered by tester, taken out or with a connector,
  sorted by any column; `#people/<account>` its panel: the account whole,
  its models, feedback and acts, Take out the account with why, Let back
  in), Gallery (`#gallery/<tab>`: Reported, Comments, In the gallery, This
  week's pick, Challenges, Tested, Taken out, each with its acts as before:
  Take out, Take out the account, Let it go, Remove, Let back in), Beta
  (`#beta/applications`, `#beta/testers`, and the beta's switch: Open or
  Off for this deployment alone, asked first; billing shown, never
  changed), Feedback (`#feedback`) and the Audit log (`#audit`: every act,
  newest first, filtered by act and words, each act's panel). `?tests=1`
  shows and acts on the site's checks' own instead. Proven by the console
  browser flow ([web](web.md)), and moderation's, comments', beta's and
  feedback's on their sections. Part B (console2, 2026-11-13) adds Plans
  and revenue, Mail, Connector and Site below, and the Overview's live
  release, a failed or late cron, the week's bounces and Supabase refusing
  the project under Needs you now; proven by the console2 browser flow.
  Part C (console3, 2026-11-13) moves Reported, Comments and Taken out into
  Moderation and Challenges into its own section, adds Data and Switches,
  Run now in Site, an account's export, sign-out and deletion in its panel,
  and Find in the bar; the old `#gallery/reported`, `comments`, `barred`
  and `challenges` are replaced by their new addresses as they open. Proven
  by the console3 browser flow.
- `the console's moderation` (`web/admin-moderation.js`): `#moderation/queue`,
  every open report of the default GET in one list, oldest first, each by
  `reportKind` (model, comment, photo, profile, list, takedown,
  counter_notice); a kind is one entry of `KINDS` (its name, row and acts
  beside Let it go); an unknown kind is drawn plainly. Sifted by kind and
  searched. `#moderation/comments` as before; `#moderation/barred` the
  accounts and the models taken out (`POST ?op=unbar_model&id=X`).
- `the console's challenges` (`web/admin-challenges.js`,
  `api/_console_challenges.js`): `#challenges`: the running one, every
  challenge by state, End it now, the set form and the year's plan each
  with a preview as visitors will see it; `#challenges/<id>` its panel
  (`GET ?op=challenge_view&challenge=N`: entries by group, rule failures,
  winners, what visitors see; 400 for no number, `ready: false` before
  console3.sql).
- `the console's data` (`web/admin-data.js`, `api/_console_data.js`):
  `GET ?op=data`: `_data_facts.json` written beside the function at deploy
  (`tools/web/data_facts.mjs`: the catalogue's sets and pictures,
  Rebrickable's tables' fetch times), the parts store's index,
  `library_arrivals_in` and the OMR's runs, `admin_usage`; egress
  `{read: false, why, href}`. Also `POST ?op=run_cron&job=J`: the four in
  `RUNNABLE` only, by its own names (409 beta_daily, 400 any other,
  `constructor` and `__proto__` among them), 503 without
  CRON_SECRET, at `ownOrigin(request)` alone (brickworks.diy, www, this
  deployment, this project's previews, loopback; else 400 and the key sent
  nowhere).
- `the console's switches section` (`web/admin-switches.js`,
  `api/_console_switches.js`): `GET ?op=switches` adds `variables` (every
  name the code reads, `here` a yes or no, `environments` from `site_env`,
  what and where; never a value or a length; one Vercel has that nothing
  reads is `unread`), `settings` (`site_settings_list`) and the notice with
  its history; `POST ?op=notice_set {words: {en, de?, fr?, es?}, tone}`
  (English needed, 300 characters a language, a language the site lacks
  dropped) and `?op=notice_clear` (404 when none shows), each audited.
- `the console's part C` (`supabase/console3.sql`, then
  `supabase/console3b.sql`'s admin_export): `site_notices`, `site_env` and
  thirteen functions only the server may call. An op of `/api/admin` is
  one of its tables' own names: any other (`constructor`, `__proto__`)
  is 404 and never audited; an act asked by GET is 405. Prove:
  `python3 tools/minitest.py tests/test_console3.py` (a real Postgres:
  db3_check.mjs and api3_check.mjs), and on a preview
  `node tools/web/c3attack.mjs <preview>` (the review's attacks: forged
  tokens, lookalike addresses, a follower's id, the notice, the grants,
  prototype names) and `node tools/web/c3export_one.mjs <preview> 3d2df783`
  (the busy test account's export: 200 in under 3 s).
- `an account's deletion` (`api/_erase.js`): `erase(account)`, the one
  deletion: Admission first (a plan not ended holds it all, 503), the
  orangecheck account Connect made, photos, pictures, feedback's files,
  then the auth user and everything keyed to it. `POST /api/account?op=delete`
  for its person; `POST /api/admin?op=delete_account&account=U {confirm,
  reason}` for the owner at their request. Both pass the one rule
  (signin7, `api/_oc.js` `stepUp`): the session read live (gone 401, not
  readable 503) and a code emailed in the last five minutes, whatever
  started the session (else 403 `fresh: false`; /settings sends the code
  and asks for it in the delete form, the console says to sign in again by
  code); an orangecheck-only account, a fresh orangecheck sign-in as
  itself instead. So does an age answer under 13 for an account older
  than half an hour (a newer one is deleted at once). Proof:
  bench/results/signin7-2026-11-26 `run_4b.sh` (signreview4's attack4b Y,
  Z), and with no network `python3 tools/minitest.py tests/test_account_erase.py
  tests/test_console3.py`: `test_only_a_code_of_the_last_five_minutes_deletes`
  (a Google, GitHub and orangecheck session and a code 301 s old, each 403
  with nothing asked; a code 240 s old deletes) and
  `test_a_console_delete_asks_a_code_of_the_last_five_minutes`. The tests'
  people sign in by a code just entered (`tests/fixtures/billing/world.mjs`
  `signIn`, `{by, ago}` for any other). For the console's delete: `confirm` must be its address
  (case and spaces aside, else 422), never the owner's own (403), 404 when
  it is gone; the audit keeps its address. `POST ?op=export&account=U`
  (`admin_export`: at most 1000 rows a table and `more` for the rest, values
  over 8 KB named by size, no secret column nor the connector's tool lists,
  never read; who follows the account a count, `followers`, never their
  accounts) and `?op=sign_out&account=U`
  (`admin_sign_out`: sessions and Claudes' grants).
- `deployment variables written down` (`tools/release/env_names.sh`, from
  ship.sh after release_live.sh): `vercel env ls --format json` (vercel@61)
  read in-process for each key and target only, posted to `site_env_note`;
  prints a count, never a value; exits 0 whatever happens.
- `the console's reads and audit` (`api/_console.js`, `supabase/console.sql`
  admin_audit): `GET /api/admin?op=overview` (counts, what needs the owner,
  the switches, the newest acts), `?op=people` (every account with its
  models, beta, connectors and barred), `?op=person&account=U` (one whole,
  with its acts), `?op=audit[&act&kind&target&q&before]` (50 a page,
  newest first, `{ready, rows, more}`); every act of admin.js run through
  `audited()`, which keeps who, what, on what, what was asked and answered,
  the status and why refused, a test's marked, and where (scope). Before
  console.sql: the reads answer `ready: false`, the acts still run, their
  answer says `audit: null`. Prove: `python3 tools/minitest.py
  tests/test_console.py` (a real Postgres).
- `the console's switches` (`api/_settings.js`, `supabase/console.sql`
  site_settings): a setting kept for one scope, "live" (brickworks.diy) or
  a deployment's host, read a few seconds per instance; the beta's switch
  (`POST /api/admin?op=beta_switch {mode}`, api/_beta.js betaSwitch) wins
  over BRICKWORKS_BETA there, so a preview's check flips its preview alone.
  `GET ?op=switches` says the beta's (mode, source, by, when, scope, ready)
  and billing's mode.
- `the console's part B reads` (`supabase/console2.sql`; api/_console_plans.js,
  _console_mail.js, _console_connector.js, _console_site.js; reads, never
  audited, behind the same gate): `GET /api/admin?op=plans` (billing off:
  said, nothing asked; on: Admission's plans with the product key, its
  customers from `admission_snapshots` by mode, comps, and with
  `ADMISSION_READ_TOKEN`, a read token limited to Brickworks, its metrics and
  events by month), `?op=mail&days=N` (`mail_events` with `beta_mail` and
  `feedback_replies`, each mail once by Resend's id), `?op=connector[&account=U]`
  (relay_tabs, relay_picks with their `calls`, oauth_grants and
  `relay_call_days`, which `api/mcp.js` counts by `relay_call_note`; a bad
  id 404) and `?op=site` (site_releases, `cron_runs_of` for each cron, which
  share_sweep and beta_daily now note by `cron_noted`, canary_runs, and
  Supabase's auth, rest and storage asked at most every 15 s). A verify
  that Supabase refuses answers 503 with where to lift it. Prove: `python3
  tools/minitest.py tests/test_console2.py` (a real Postgres).
- `Resend's word on each mail` (`api/_console_mail.js`, an op of
  `api/otp.js`): production's `RESEND_API_KEY` may only send (GET /emails
  401 restricted_api_key), so Resend tells instead: `POST
  /api/otp?op=mail_event`, verified as Svix signs (`svix-id`,
  `svix-timestamp` within five minutes, `svix-signature` v1 HMAC-SHA256 over
  `id.timestamp.body` with `RESEND_WEBHOOK_SECRET`): 404 with no secret, 401
  unsigned, kept once by its event id in `mail_events` only when it is from
  brickworks.diy (others 200 `kept: false`); each send carries its kind as a
  Resend tag. A unit's preview has the checks' own public secret
  (`tools/deploy.sh --unit`), which keeps only mail to resend.dev.
- The connector's half is in [web](web.md) (`POST /api/mcp`): hello needs the
  session, records `relay_tabs.owner`, refuses another account's address
  (403), and work goes only to a tab with an owner, and only while the
  sign-in its hello came with stands (`relay_tabs.session`): Sign out
  everywhere ends a tab's own address within 5 s too.
- `Claude's OAuth sign-in` (`api/oauth.js`, `api/_oauth.js`,
  `supabase/oauth.sql`; written up with sources in `docs/CONNECTING.md`):
  one connector address for everybody, `https://brickworks.diy/api/mcp`, that
  Claude signs in to as MCP's authorization spec says. Asked with no token the
  relay answers 401 with `WWW-Authenticate: Bearer resource_metadata=…,
  scope="build"`; `/.well-known/oauth-protected-resource[/api/mcp]` names the
  site as the authorization server; `/.well-known/oauth-authorization-server[/…]`
  (issuer = the request's own origin, so a preview is its own issuer) offers
  S256 PKCE only, public clients, Client ID Metadata Documents
  (`client_id_metadata_document_supported`, which is what makes claude.ai use
  `https://claude.ai/oauth/mcp-oauth-client-metadata` and Claude Code
  `…/claude-code-client-metadata` instead of registering) and RFC 7591
  registration at `/oauth/register`. A document client is fetched (https,
  public host, 5 s, 10 KB, no redirects) and kept an hour. Return addresses
  match exactly, except a loopback one may name any port (RFC 8252; Claude Code
  picks one per session). `/oauth/token`: a code (two minutes, once — spent by
  a failed attempt too) with its verifier for a Bearer token (an hour) and a
  refresh token (rotated on use; the old one is answered again within 30 s, a
  retry, and after that ends the whole connection). Tokens and codes are kept
  as SHA-256 only. `/oauth/revoke` (RFC 7009): a refresh token ends its
  connection, an access token itself. The account's own:
  `GET /api/oauth?op=connections` (Bearer session: id, client — "Claude",
  "Claude Code" or what it registered as — since, last used — and `before`:
  whether the account has had Claude connected, kept in its server-only record,
  Supabase's `app_metadata.claude_connected_at`, written when claude.ai's client
  connects and when Disconnect ends one, so it outlives the Disconnect) and
  `POST /api/oauth?op=disconnect[&id=]`. A connection is deleted with its
  account. **Asked once** (2026-10-14): `POST /api/oauth?op=remembered` (Bearer
  session, the request's fields) answers with a code at once when the account
  still holds a connection (`oauth_grants`) to that same client — by its id,
  never its name — at the same return address, for this server; otherwise
  `{ask: true}`. A loopback client is remembered at the port it was allowed on.
  Disconnect, a revocation and a replayed refresh token delete the connection,
  so the next one asks again. Issuing tokens tells the account's open tabs
  (`brickworks/connected` on the relay), so the panel says so at once.
- `connect Claude sign-in page` (`web/authorize.html`, `web/authorize.js`,
  served at `/oauth/authorize` with its own security policy and no
  cross-origin isolation headers): checks the request first
  (`/api/oauth?op=check` — an unknown client or an undeclared return address
  is refused on the page; other faults are shown with a link back to the client
  carrying the OAuth error — never forwarded by themselves, since anyone may
  register a return address and an automatic forward would be an open
  redirector);
  uses the app's kept session in that browser if there is one (renewed and put
  back, like the admin page), else the email code (`/api/otp`, redeemed with
  Supabase) and keeps the new session where the app looks, unless the app here
  is signed in as someone else; then one question, naming who asks and the host
  the answer goes back to (with a warning for a loopback program); Allow posts
  `op=approve` with the session and follows the answer back to Claude. Signed
  in (either way), the page first asks `op=remembered`, and an account already
  connected to that app goes straight back with its code, asked nothing ("You
  allowed Claude before…"). **Another app** (2026-10-29): `op=check` says
  `claude` (Claude or Claude Code) and the label, also on a refusal where the
  client is known; for any other app (ChatGPT) the page names it wherever it
  said Claude, its title is "Connect <app> to Brickworks", Claude's settings
  paragraph and Connect Claude (`.for-claude`) are hidden and a neutral one
  (`.for-other`) shown, and before the check a request whose client_id is not
  claude.ai's says "your app". For Claude the page reads as before.
- `review sign-in page` (`web/review.html`, `web/review.js`, `/review`,
  2026-11-03, docs/directory/claude.md): where an app directory's reviewer
  signs in. Everyone else signs in by an emailed code, which a reviewer could
  not receive, so the review account is at a Resend test address with a
  password (`tools/web/relay_account.mjs review` makes it, password in `.env`
  as `BW_REVIEW_PASSWORD`), the only kind a password signs in to. The page
  refuses any other address before asking, keeps the session where the app and
  the connector's sign-in read it (`signInWithPassword` in `web/account.js`),
  then lists the next steps (open the app, connect at `/api/mcp`). Linked from
  nowhere, `noindex`, English only.
- `ChatGPT, and any client that signs` (`api/oauth.js`, `api/_assertion.js`,
  `supabase/oauth_keys.sql`, 2026-10-29, docs/PROVIDERS.md P1): ChatGPT's
  document (`https://chatgpt.com/oauth/client.json`) says `private_key_jwt`;
  the metadata lists it with `token_endpoint_auth_signing_alg_values_supported:
  ["RS256"]`, so ChatGPT signs. A document's way is the one it prefers
  (`token_endpoint_auth_method`), else "none" if it lists it, else signing;
  keys only at an https `jwks_uri` on the document's own origin (kept an hour,
  read again at once for an unknown kid, at most once a minute). A client that
  signs must send `client_assertion` (RS256; iss = sub = client_id; aud the
  issuer or `/oauth/token`; exp ahead and within an hour; jti spent once in
  `oc_spend` under `oauth:<sha256>`); an assertion is checked whoever sends it.
  Registration takes `private_key_jwt` with inline `jwks` only. Claude's rows
  never name the new columns. The relay gives any client but Claude's the tool
  list with every array's `items` said and all three hints (`toolsWithTabs`,
  `portable`), Claude's word for word as before. Tests:
  `tests/test_oauth_clients.py` (minitest/pytest, node).
- `who is calling` (`api/_oauth.js` `clientLabel`, `api/mcp.js` `callerMeta`,
  2026-11-02, docs/ANY_ASSISTANT.md U1): a connection is labelled by what was
  checked: a known published document (Claude, Claude Code, ChatGPT, Codex,
  VS Code, Zed) or a known host its codes go back to (claude.ai, chatgpt.com,
  Gemini's `oauth-redirect*.googleusercontent.com`, teams.microsoft.com,
  perplexity.ai, x.ai, cursor.com, vscode.dev); else the name it gave, as is
  for a loopback or app-scheme return (Claude Code when it says Claude), and
  for an https one unless it claims an assistant or maker (`CLAIMS`), which is
  then its return host ("not-claude.example"). That label is the sign-in page's,
  Account's, the tool list's shape (`isClaude`) and every tools/call's
  `_meta["brickworks/who"]`; the relay drops every `brickworks/` key a client
  sent (a tab's own address gets no who: the tab says Claude). The tab keeps it
  on each chat (`ClaudeConnector.chats[].who`) and the history names the step
  by it (`CommandSocket.who_of`).
- `refresh that keeps an assistant connected` (`api/oauth.js` token, 2026-11-02,
  U2): a client that proves itself at the token endpoint (a secret, post or
  Basic, or a signed assertion: `callingClient`'s `proved`) keeps its refresh
  token, its expiry moved 90 days on, and gets a new access token; a public
  client's is replaced, a retry within 30 s answered, and one sent again after
  that ends the connection. Tests: `tests/test_oauth_clients.py`.
- `every assistant's sign-in` (`tools/web/clients_check.mjs`): each documented
  shape (Claude, ChatGPT's document and a ChatGPT-shaped client signing with
  its own key back to chatgpt.com, Codex, VS Code, Zed, Gemini with a secret,
  Gemini CLI, Cursor, Microsoft Copilot with Basic, Perplexity, Grok, a
  nameless client, one calling itself Claude) named on the page, given its
  list, its call reaching a played tab with its own `brickworks/who` replaced by
  the label, refreshed, Account's list, and the first refresh token again 32 s
  on: kept by those that prove themselves, ending the public ones.
- `ChatGPT connector flow` (`tools/web/chatgpt_flow.mjs`, check `chatgpt`):
  discovery; ChatGPT's real document named on the page, its code refused
  without its signature and with another key's; a stand-in client holding its
  own key registers, trades a code with an assertion, initializes as
  `openai-mcp`, lists 63 tools (no bare arrays, three hints each), calls
  `search_parts` into a played tab of a throwaway account; refresh with a
  fresh assertion, the same one again and none refused; Claude Code's list on
  the same account the tab's as sent. `--out`: the page at 390/1280 light and
  dark, no word of Claude, Allow landing at chatgpt.com (stood in). Passed
  locally against `relay_server.mjs` 2026-10-29.
- `share panel` (`src/ui/share_panel.gd`, File › Share… and Share on the
  toolbar, `tool_share`; since 2026-10-12; a BwDialog since 12-06, a sheet on
  a phone, through BwPanel: the model's picture at its top, its form on
  BwField, one primary (Publish; Sign in while nobody is), closed by its ×
  (`share_done`) and Escape, its first open drawn within 300 ms by
  `panels_probe`; one job since uxfixB, uxaudit3 #4, 12-08: Full's few are
  the picture, the name, List it in the gallery and Publish, the challenge's
  Enter and Ask the builders under More options, the heading in the
  SectionHeader role, the guidelines one RichTextLabel sentence
  (`share_guidelines`, the whole line its target); `uxfixb_probe`,
  `sharesimple_probe` (c)): publishes the open model as the
  signed-in account (`POST /api/share`, [web](web.md)) — its LDraw
  (`ModelStore.to_text`, made parts and prints inside), the name, the name to
  credit only when Show who made it is ticked (offered from the address before
  the @, never sent unticked), and a 1200 x 630 PNG of the model from where the
  view looks, on a light ground (`Picture.take`, 800 x 420 if it would pass
  560 KB). The link comes back with Copy link and **See its page** (a link
  under it in every layout, `share_open`, the model's page in a new tab;
  firstshare 12-09, it was Open behind More options), Copy embed code and
  Unpublish. **Share it** (`Main.share_it`, firstshare 12-09): the first
  build's end card (`first_build_share`) and the bell's offer at a model's
  first save (`notice_act_share_offer`, `ModelStore.first_save`, once, never
  while the first build runs) open the panel and publish by link in the same
  press, not listed; signed out the panel's Sign in to publish is the door;
  `first_build_probe` (i) and (j); the bell's offer pressed once another
  model is open shares nothing and says so, (k). It is kept with the model as `0 !BRICKWORKS SHARE <id>` in the
  autosave and saves (`ModelStore.share_id`, `with_share`, `share_in`; never in
  what is published or exported), so publishing the same model again updates
  the same link, and "Publish again" after Unpublish brings it back there. A
  link that is another account's (403) or gone (404) is replaced by a new one;
  New and Clear forget it. Shared from a saved model, the link's line is
  written into its saved file in the same act (`ModelStore.keep_link`,
  `_write_link`: through the gate, a version kept, the browser not asked to
  keep storage), so the tab's dot never comes back for a share (uxaudit11 #4,
  loopfixB 12-12). **After the link** (uxaudit11 #3): while the link holds
  the model as this panel published it (`_link_now` "current": the model's
  `model_revision` in its world and generation, and every value the form
  sends, `_form_now`), the foot's one primary is **Send** (`share_send`: the
  device's share sheet, `navigator.share`, where a finger works the panel on
  the web and the browser has one; "Sent." once it says) or **Copy link** at a
  desk (`share_send` is then `share_copy_link` too, the one beside the link
  put away), with **Done** (`share_finish`, puts the panel away); Share it /
  Publish (Update the link) are hidden. Changed since: Update the link the
  primary again, Done beside it. A link from before (another run, another
  model in the panel: "unknown") shows Update the link as a secondary beside
  Send. Work in progress keeps Publish as finished. `page_state` `primary`,
  `link_now`. Proof: `sharer_probe` (windowed, `-- --lang=de` at 1280, English
  at 390), `share_flow --signed-out` a. and a2. (a phone with navigator.share
  stood in for: Send the primary, the sheet given the link),
  `first_build_flow --to-end` (unlisted_run.sh: German 1024 light, the
  primary, the tab not dirty after Share it). **The link said once**
  (uxaudit14 #7, growthA): a link listed nowhere, signed out, says it in one
  line, "Anyone with this link can open it." (`GUEST_LINK`; the intro, which
  said it before the link, gives way: `page_state` `intro` ""), and Use a Hero
  picture (`share_hero`) and the guidelines' line are under More options for
  it (`page_state` `hero_shown`, `guidelines_shown`); `share_flow
  --signed-out` a., `trystudio_probe` (d). Signed in too (polishC): once a
  link is made the intro gives way to the status line ("Shared at this link,
  8 parts. ..."), and with List it in the gallery unticked (a link listed
  nowhere, `_listed_nowhere`) Use a Hero picture and the guidelines' line are
  under More options; ticked, both are back up front, and before any link
  the guidelines stay under Publish (`age_flow`). `share_flow` 1. (listed:
  no intro, the guidelines shown) and 4. (unlisted, More options shut: no
  intro, no Hero, no guidelines; `9b3_listed_nowhere.png`).
  **Email me when someone opens it**
  (growthA, uxaudit14 #1, `_make_watch`): under every made link, signed out,
  "Email me when someone opens it or makes their own version"
  (`share_watch_said`) with an email field (`share_watch_email`) and Email me
  (`share_watch_go`): pressed, the one door (`Account.ask_for("watch",
  address)`, its title "Sign in to hear when someone opens your link") comes
  up on the code, the address's code already sent (`SignInGate.ask` →
  `SignInForm.send_to`); once in, `POST /api/share?op=watch {id, on, claim}`
  (`SharedModels.watch`: this browser's claim adopts the link,
  `unlisted_links.claimed_by`) and the line says "On: we email you at …" with
  Turn off (`share_watch_off`). Signed in and the link's owner, one press
  (`GET ?op=watch` asked once a link and account, `SharedModels.watching`);
  hidden with no link up, in a Build together session, for a link not the
  account's (403), and where the deployment has no such mail (503 / ready
  false). `page_state` `watch` {state: ask | offer | on, said, address,
  closed}. After Send it back (`FirstActs` "made"), the bar's quiet "Email me
  when someone opens it" (`first_back_watch`, `acts` page state `watch`)
  opens Share on that link with the field ready (`Main._watch_sent_link`,
  `SharePanel.focus_watch`). Proof: `share_flow --signed-out` a. (offered),
  `recipient_flow --ask` 7b-7c behind a `--live-db` relay holding
  `unlisted_links,unlisted_shares,link_watch,link_mail` (the throwaway signs
  in by the field, the link claimed, the watch on, a second browser's open
  records one mail in `link_mail`, a third still one; the throwaway erased).
  Opening the panel asks
  `?op=mine` whether its link
  is up or taken down. Signed out, its one act is Sign in to publish (the one
  primary, `share_sign_in`), with no Publish or Share progress and no second
  line (SharePanel._signed_out, uxfixB 12-08); signed in, Publish is the one
  primary. **List it in the
  gallery** (`share_list`, 2026-10-13): off for a model with no link, set from
  `?op=mine` for one with (so updating a listed link does not unlist it), and
  disabled with a word when Brickworks took the model out; sent as `listed`
  on every publish, and the status says when it is listed. A model copied with
  Open in Brickworks sends `remixed_from`. Beside Publish (2026-10-18):
  "Publishing means you agree to the guidelines" (`share_guidelines`, opens
  `/guidelines` on the deployment). For an account under 13 List it in the
  gallery and Show who made it are off, with a line why; `page_state` says
  `list_disabled`, `credit_disabled`, `young` and `guidelines`. Listed with
  Show who made it unticked (feedself, 2026-11-26), one line under the two
  (`_unnamed`, `_follow_unnamed`, `page_state` `unnamed`): "Listed without
  your name, it will not be on your profile or in your followers' feeds.",
  in de/fr/es (`locale/*.po`); gone with the name shown or the listing off.
  `share_view_probe` checks all three and draws `8c_listed_unnamed.png`.
  **In Simple** (sharesimple, 2026-11-29, docs/APP_UX12.md unit 5; it had
  opened Full's whole form, 14 controls): the same panel shows the name, List
  it in the gallery, Publish and Close, and once it has a link the link in
  words with Copy link a row wide (`_link_said`), one tap: 5 or fewer
  (`controls_shown()`, `page_state` `simple`, `more`, `shown`, `tall`). Every
  other control of Full's form is behind **More options** (`share_more`,
  "Fewer options" to fold it): the very same controls with the same values,
  so what is set there publishes exactly what Full's form sends, and what was
  set and put away is still sent (`_show`/`_wants`: what is sent follows the
  panel's own logic, never whether Simple hides it). Full's form, its words
  and its height are as they were, its scrolls decided again whenever what it
  holds changes size (`_set_scrolls` on the column's `minimum_size_changed`:
  decided only as it opened, Publish's link rows made it taller than an
  iPhone SE with nothing scrolling, Close under the screen; devicewalk2,
  2026-12-03), and grown into scrolling as one while open it scrolls the
  link, or Publish's row before there is one, into view
  (`_keep_acts_in_view`: from its top the unfolded form pushed both below
  the screen); the panel follows the layer while open
  (`follow_layer` from `Main.use_controls`) and is as tall as Simple's few
  (`wanted_tall`, `relaid`). Ask the builders' box starts empty in both, the
  step's question its hint (`ask.hint`), sent when nothing is typed; the line
  over it follows the model while the panel is open (`_process` on
  `world.revision`), a painted part named in its new colour. Words in
  de/fr/es. Proved by `sharesimple probe` (`src/dev/sharesimple_probe.gd`,
  `PROBE_SIZE=390x844 tools/probe.sh sharesimple_probe -- --pictures=DIR`,
  at 375 x 667 and at 1280 x 800; it taps a control only once it is in
  sight, brought there by a finger's drags on the form or the wheel
  (`src/dev/probe_sight.gd`, as share_view and share_play press; at 375
  Publish under More options sits past the screen's foot until the form is
  dragged, share375) and `sharesimple browser flow`, the preview check
  `sharesimple` (`tools/web/sharesimple_flow.mjs`: 1280 Chromium, 390 WebKit,
  820 by a finger; Simple chosen by the top bar's switch, controls_simple, pressed where drawn, or by
  More's Simple tile, phone_tile_simple_mode, where a finger's bar has no room for the switch; nothing
  published or asked).
  **Full's few, under the toolbar** (sharefull, 2026-12-05, docs/APP_UX13.md
  unit 3; Full's form was about 18 controls drawn over the menu bar, its tick
  boxes a few points wide on a phone): Full shows the name, List it in the
  gallery (this week's quick build under it), Publish, the link and Copy link
  (the strong colour once there is a link, Publish's before), Enter, Ask the
  builders and Close, 8 at most (`controls_shown()`; Open the thread is a
  link, as the guidelines are); the rest (`_more_only`: who made it, about,
  tags, kind, licence, what changed, Share progress, the challenge's way,
  Opens, Copy embed code, Unpublish) behind its own More options
  (`show_more`, which Enter and Share progress also call when the name to
  credit is wanted). `controls_by_name` names only what is shown, in Full as
  in Simple. On a desktop `keep_under` stands it GAP under the foot of the
  menu bar and toolbar (Main's fit after `_inset`); in the layout for a
  finger (`_for_a_finger`, TouchSizing's group) Full's rows are 44 pt and its
  tick boxes 22 pt, as Simple's. The question box shows its start once let go
  or asked. **Ask without the step work**: a model Ask must publish first is
  published with `quick` (no `SharedPages.attach_tested`: no carried steps,
  no Tested finding, `tested_said` "Not tested yet: Publish tests it."),
  "Asking in Talk…" said at the press; on a phone the step work held a
  question over a minute. Proved by `sharesimple probe` (c) at 1280 x 800 and
  390 x 844 (8 or fewer, 0 px over the bars, no control under 44 pt, Full's
  More options = Simple's) and `askhelp probe` (a) (the ask's publish carries
  no steps and no tested, "Asking in Talk…" within 2 frames of the press).
  **Pictures for both themes** (2026-10-24, docs/SOCIAL.md U15): beside that
  PNG, which link previews on other sites keep, the same render with nothing
  behind the model (`cutout`, a PNG under the same limit) for the model's
  page, and the cards' picture drawn again framed four to three (`thumb`,
  480 x 360 WebP with alpha, at most 60 KB), so the site draws each on its
  theme's own ground; `Picture.on_ground` is the light ground, which
  `GalleryTool` also puts a cut-out on before a session is shown it.
  **Who laid its parts** (U16): `made_with`, sent when the app knows
  (`ModelStore.made_with`: "hand" for a model begun empty here, "assistant"
  once Claude laid parts — the panel's designer (`Assistant.MAKER`), a
  session's call, `BestOfTwo` — "brickify" once Brickify did, read from who
  laid each part standing or held by a step (`BrickWorld.Brick.maker`,
  undokeep3), so an undo takes it back; "" for a file that does not say,
  which sends nothing). Kept as `0 !BRICKWORKS MADE <way>`
  with the autosave and saves (`with_share`, `made_in`), never in what is
  published; Clear and a model begun empty make it "hand" again. Proved by
  `made_with_probe` (headless, the app as it opens, a session's real call)
  and `share_view_probe` (the three pictures and what is sent; red on base).
  **Whether its page says so** (2026-11-23, the owner): nothing public says
  how a model was made until its owner chooses (`supabase/made_with_shown.sql`).
  For a model made with the assistant or Brickify, Share has one box after
  List it in the gallery (and the quick build's box under it), unticked, `share_say_made`: **Say it was made
  with the assistant** (or **with Brickify**); none for a hand-built one.
  `SharePanel.made_fields` sends `made_with` and, where the box is offered,
  `made_with_shown` as it is left; a link's own choice is put in from
  `?op=mine` (`made_with_shown`, read where the column is). `made_with_probe`
  checks the box for each way, unticked, and what is sent ticked and not.
  **Who modelled it** (gallery261, 2026-10-25): a model the Library opened,
  somebody else's from LDraw's Official Model Repository, is published with
  its credit in it (`0 !BRICKWORKS CREDIT {by, licence, page, from}`,
  `ModelStore.credit` through `with_share`, before its steps are tested),
  so its card and page say who modelled it and its licence words credit
  them ([web](web.md) `who modelled a shared model`). Only that line: the
  link's own `SHARE` line is never in what is published. The same for a file
  of the Library's opened from disk (filecredit). Share's form for somebody
  else's (`SharePanel._theirs`, `_follow_theirs`): offered under the
  Library's name, `share_modelled_by` under it saying "LDraw model by <by>,
  <licence>: someone else's model. Shared or listed, its page credits them,
  and you as who shared it." in Simple and Full, the licence theirs and
  fixed (CCAL 2.0 sent as `cc-by-2.0`, `THEIR_LICENCES`; its words credit
  them, never "crediting you"), "Show who shared it" for the sharer's box,
  and Enter's words and tooltip (`SharePanel.listing_words`) listing it as
  theirs. `page_state()` says `modelled_by`, `licence_shown` and
  `licence_said`.
- `Open in Brickworks` (`main._maybe_copy`, `/app?copy=<id>`): the viewer's
  button. The app as everyone gets it, sign-in screen and all; once somebody
  is signed in and what was on the baseplate is back, the shared model is
  fetched and opened, what was there is saved first if it had unsaved work
  (not the untouched example), the copy waits for its parts and is saved under
  its own name — "Name (copy)" if one of theirs has it — with no link of its
  own, and the address loses its `?copy=` so a reload makes no second copy,
  once the tab's autosave holds it under that saved name (viewfix: the save
  marks the autosave due, `ModelStore._autosave_follows`; before, a reload
  brought it back under the link's name and Save went over theirs). A link
  none of whose parts this build can show is not left as the example car:
  its text is kept among their models as shared, credited, under a free
  name, for a later build to open, and a lasting notice says so
  (`Main._not_copied`, `ModelStore.keep_unopened_copy`; viewreview F2); the
  untouched example car it was to replace is taken off, so Save never puts
  "Car" among their models in the copy's place.
  It knows the link it came from (`ModelStore.remixed_from`, kept in its
  saves as `0 !BRICKWORKS REMIX <id>`), so shared, its page says what it was
  remixed from.
- `sign a machine in` (`src/dev/sign_in.gd`): for a windowed app driven from a
  checkout (`--mcp` and `tools/brick.py`, a look by hand), which opens on the
  sign-in screen like anyone's. Mints the code with the admin API (needs
  `.env`), redeems it as the app does, keeps it where the app keeps its own.
- `signup check` (`tools/web/signup_check.mjs`, 2026-10-23): every account is
  made on the server, by the admin users API (`api/otp.js`, then its code by
  the admin `generate_link`, orangecheck's sign-in and the test sessions), so Supabase's own
  public sign-up must be off and "Confirm email" on: `disable_signup: true`,
  `mailer_autoconfirm: false`, with anonymous, phone and every other provider
  off. Measured open on 2026-10-23 (`false`, `true`): a password sign-up at an
  unused address came back confirmed with a session `/api/account` took as
  signed in. Nothing here can change it (the dashboard, or a Management API
  token, which `.env` does not hold): orangecheck's session turned both, and
  TOTP enrolment off, on 2026-10-24 ~09:55Z.
- `sign-in canary` (`GET /api/otp/canary`, `api/_canary.js`, 2026-10-24):
  Vercel's cron, daily at 04:47 UTC with `CRON_SECRET` (`tools/deploy.sh`
  writes it beside the sweep's), holds those settings by behaviour, at
  Resend test addresses: (a) a public sign-up refused `signup_disabled`, no
  account left; (b) an account the admin API made unconfirmed: its password
  refused `email_not_confirmed`, the public `/otp` (which would sign it up
  again and confirm it) `signup_disabled`, still unconfirmed; (c) a new
  address given a code by `api/otp.js`'s own `mint` and `deliver` (exported
  for it), redeemed, the session taken by `api/_auth.js` `verify` (amr
  `otp`), TOTP enrolment refused `mfa_totp_enroll_not_enabled`. Each judged
  by Supabase's own error code, so a trigger refusing the same call cannot
  pass for the setting. And (d), orangecheck Connect's key works:
  `connectDelete` for a made-up user id (`canary-<ms>-<hex>`) answers
  `unknown_user` (an `invalid_api_key`, an outage or no key where the signing
  secret is fails it; a deployment with neither orangecheck key, a unit's
  preview or a checkout, skips it and says so), since without the key a
  Connect account's deletion is paused. Its accounts deleted whatever happens, a cut-off
  run's at the next start (`delivered+canary-[abc]-<ms>-<hex>@resend.dev`
  only). 200 or 500; each run a row of `canary_runs` (`supabase/canary.sql`,
  server only); a failed run mails `MASTER_EMAIL` once, naming each failed
  check and what came back (`skipped: no RESEND_API_KEY here` on a unit's
  preview). `mailer_autoconfirm` alone cannot be seen while sign-up is off:
  (b)'s `/otp` is where it would act. `canary check`
  (`tools/web/canary_check.mjs`) runs the same from a checkout.

- `sign in with orangecheck` (2026-10-23; `api/orangecheck.js` POST
  `?op=signin`, `api/_oc.js`, `web/account.js` `orangecheckButton` and
  `exchangeOrangecheck`, `supabase/orangecheck.sql`): the site's sign-in
  dialog has **Sign in with orangecheck** under the email code ("A Bitcoin
  wallet, email, Google or GitHub. Brickworks gets an id for you, not your
  address."). Since signinux (2026-11-14) the two are equal ways in, each a
  `.cta.wide` the form's width and 44 px, "or" between (`dialog .or`), and
  orangecheck's window is followed (`orangecheckButton`'s `onOpen` and
  `onOutcome`, its `popup.signal` to cancel): while it is open the dialog
  shows `.waiting` ("Finish signing in in the orangecheck window", Show the
  orangecheck window, Cancel); closed unfinished, blocked or failed, the two
  ways come back with `.oc-said` under the button in orangecheck's words
  (`data-tone` calm, blocked or bad), the focus on the button. Proven by
  `tools/web/signin_flow.mjs --only=orangecheck` (its window stood in). Since step 4 (2026-10-24, oc225) every such button (the
  dialog's, /settings' Link orangecheck, an orangecheck account's delete) is
  our own `.cta.ghost` with `data-oc-sign-in`, made orangecheck's by its own
  code: its mark, its busy state, its window opened from the click, and
  how the window ended said in its words (`OUTCOME_COPY`), and the nonce
  orangecheck's window asks for said back to that window alone. Since
  ocbutton (2026-12-05) the mark is orangecheck's tile (`mark: "tile"`, the
  orange check on its own ink square, the variant for any ground; mark
  0.4.0) at 20 px, as large as Google's and GitHub's marks, 10 px from the
  words, which wrap balanced and centred; in the dialog every way's mark
  stands 12 px in from its button's start, one column down the stack, the
  words centred (`dialog .cta.wide.way-in`, `[data-oc-sign-in]`); Google's
  and GitHub's links are `.way-in`, not `.way`, which the FAQ's own cards
  use (it laid them out in a column, the mark over the words, 74 px tall
  there); a ring turns beside the words while
  the window is open (`[data-oc-sign-in][aria-busy="true"]::after`); and the
  dialog says one quiet line under its ways in, never two: the made line
  (`#oc-made-line`) where Connect is set up, else what orangecheck is
  (`#oc-why`), neither while waiting (`notes()` in `askToSignIn`). That code is
  me-client 0.68.0's (the server's checks 0.68.0's too since claimlink), served from here (`web/oc-button.mjs`,
  `web/oc-button.css`, made by
  `tools/web/vendor_orangecheck.sh` with the server's checks in
  `api/_orangecheck.js`); the token it hands back is checked (`checkOcToken`;
  audience from configuration: brickworks.diy alone in production, a Preview
  deployment's own `VERCEL_URL`, or a loopback `OC_AUDIENCE` on this machine;
  orangecheck's keys unreadable is 503; `rh` required; the project's rule,
  `{min_sats, min_days}`; the list of ended
  sessions, which must be readable), spent once (`oc_spend`), and exchanged
  for a Supabase session minted with the admin API (the account marked first
  if it is not), bound to the token's `rh`, `aud` and `iat` (`oc_sessions`)
  before it is handed out, and only while the did is still the account's
  (else the session is ended, 409); the token is then
  ended at orangecheck. A new did is a new account, address 32 random hex
  `@oc.brickworks.diy` (never derived from the did), `app_metadata.orangecheck`
  true, keyed in `oc_identities`. That address gets no code (`/api/otp` 422)
  and no digest (`_comments.js`), is never shown (`/settings` says "Signed in
  with orangecheck", hides the email choices), and the account is deleted
  with a fresh orangecheck sign-in as itself instead of the typed address.
  Needs `OC_PROJECT_KEY` and `OC_SIGNING_SECRET` (Vercel: the secret in
  Production alone); without either nobody signs in with orangecheck, and
  where the deployment has no signing secret (a unit's preview) the button is
  drawn and a sign-in says it is unavailable; production without both takes
  no token, and says so in its log at every start. Offered to everybody, on
  every page and in the app's sign-in screen:
  `ORANGECHECK_FOR_EVERYONE` in `api/_oc_config.js` is the one switch (step 1
  alone kept it to a tab opened with `?oc=1`, a flag oc205 removed), told to
  pages and the app by `/api/account` as `orangecheck: {ready, everyone}`.
  Where the docs fell short, and orangecheck's review and its fixes:
  `docs/ORANGECHECK.md`. In the web
  app the sign-in screen has **Sign in with orangecheck** too
  (`signin_orangecheck`, `src/ui/sign_in_form.gd`; the desktop's is below): it goes to
  `/profile?then=/app…`, which opens the dialog by itself and, signed in,
  goes back (`web/profile.js`; only ever to `/app`). Linking from
  `/settings` (`GET ?op=status`, `POST ?op=link`, `?op=unlink`) asks for a
  code emailed in the last five minutes (`amr` `otp`; a password only for a
  `@resend.dev` test account), never a session orangecheck started
  (`api/_oc.js` `codeOf`); so does deleting an account with its own email
  from a session orangecheck started (403 `fresh: false`, and /settings
  asks for the code in the delete form); the address is told; unlinking
  ends that id's sessions, the Claude connections it approved and their
  codes not yet exchanged. Each authenticated request of an account
  marked `app_metadata.orangecheck`, or at a made-up address, asks
  `oc_session_of` (held 5 s): a gone session is refused, and one
  orangecheck started is refused and deleted once ended everywhere or once
  its did is no longer the account's, and reads but does not write while
  orangecheck cannot be asked; a made-up address's session orangecheck did
  not start is refused and deleted (`api/_auth.js` → `api/_oc.js`
  `sessionStanding`). Every other account's token is asked after the same
  way (`stillSignedIn`, one read cache shared with `_oc.js`, a gone session
  held for good): once its session is gone (Sign out everywhere, the app's
  Sign out, a deletion) it is 401 "You were signed out. Sign in again." on
  every route, within 5 s on every instance; a read with no answer in 3 s
  (`SESSION_READ_S`), not reaching the database, or answered 5xx is asked
  once more 250-500 ms later (`SESSION_TRIES`, `SESSION_WAIT_MS`; never
  after a 4xx, 401 and 403 included), so a slow moment costs a few seconds,
  not the 503; only while both tries fail do reads go on and writes get 503
  "Brickworks could not check your sign-in just now", so a slow database
  holds a call about 6.5 s, not 15; a token with no `session_id` is
  not asked after (`tests/test_signed_out.py`: slow once, 5xx once, slow
  twice, 401/403; on a deployment,
  `node tools/web/signed_out_check.mjs <url>` with `.env` sourced signs a
  throwaway out by `admin_sign_out`, expects 401 on 4 app and 4 site
  routes at once, and the same answers as before from a new sign-in).
  Any session signed in by password, but a test
  account's, is refused (403) and deleted (`api/_auth.js`), and Supabase
  refuses setting a password on any account but a `@resend.dev` test
  account's, and any change of address (`supabase/no_new_ways_in.sql`, a
  trigger on `auth.users`; its dry run `tools/no_new_ways_in_try.sql`), a
  sign-in by password on such an account (`auth.mfa_amr_claims`), and any
  second factor; and the account a public sign-up makes (its user data says
  `phone_verified`; refused as it commits) until
  `supabase/drop_no_public_sign_up.sql`, since sign-up is off and the canary
  holds it. The keys a
  page holds reach nothing in the database (`supabase/no_client_access.sql`,
  then `no_client_access_models.sql` once oc205's release is live; read by
  `supabase/client_exposure.sql`); `api/otp.js` makes a new person's account
  through the admin API, then asks `generate_link` for its code, so it needs
  no public sign-up (`signup check` holds that it is off). A connection approved in one carries its `rh`
  (`oauth_grants.oc_*`), and its code is refused once the did is unlinked. Site pages send
  `Cross-Origin-Opener-Policy: same-origin-allow-popups` so the window can
  answer; `/app` and `/b/` keep `same-origin`. In the app the button carries
  orangecheck's tile (`assets/ui/orangecheck-mark-tile.svg`, mark 0.4.0,
  since ocbutton 2026-12-05) at 20 units square, 10 from its words, as
  Google's and GitHub's marks, each mark 12 units in from its button's start
  (`SignInForm.MARK_INSET`, `_inset_marks` on every theme change) with the
  words centred, and a 44 px target; Tab reaches every way in
  (Email me a code, Google, GitHub, orangecheck) with the app's focus ring
  (`FocusGuard.ring`), and the form says one quiet line under them: the made
  line where Connect is set up, else what orangecheck is. The page the
  browser shows when a desktop sign-in comes back to the app
  (`OrangecheckSignIn._reply`) is a card in the site's colours, light or dark
  as the browser is, with orangecheck's tile over its words for orangecheck's
  own sign-in (`oc_listener_probe` reads its words).
- `orangecheck account merge` (2026-10-24, oc225; `api/_oc.js` `merged`,
  `keepHandle`, `supabase/orangecheck_merge_connect.sql`): every token's
  `rh` is kept with its did (`oc_handles`, gone with the did, moved with
  it). A did new here whose token carries `merged_rh` (me-client 0.45.0
  `matchMergedUser`) signs in to the one account those handles name: the
  account's did becomes the new one, what the old did started there ends,
  its address is told; handles naming two accounts sign in to neither and
  make nothing (409, in words); an unlinked did's handles name nobody.
- `orangecheck Connect` (2026-10-24, oc225; around every sign-in since
  signin3, 2026-11-24, the box and `?op=connect` gone at the owner's word;
  `api/account.js` `wrapOrangecheck`, `api/_oc.js` `ensureOrangecheck`,
  `provision`/`unprovision`, `oc_connected`): where `/api/account` says
  `orangecheck.connect` (the deployment has `OC_CONNECT_KEY`; a unit's
  preview never does) the sign-in dialog says, in one line with a link to
  `/docs/account#orangecheck` (`#oc-made-line`; the app's form the same,
  `signin_made`), that signing in without orangecheck also makes the
  orangecheck account, and no box is drawn. The server makes it after its answer, never in a
  sign-in's way (`afterAnswer`): at `GET /api/account` for a session whose
  sign-in (any amr's timestamp) is under 15 minutes old (`signedInJustNow`),
  and at the age answered 13 or over, for an account 13 or over, without an
  orangecheck sign-in id (`oc_did_of`) or one Connect made
  (`oc_connected_of`): it claims the ask in one statement
  (`oc_connect_claim`, `supabase/sign_in_ways.sql`: of six first requests
  at once, one asks, and none again within a minute) and calls
  `connectProvision({consent: true})` with the account's `email`,
  `emailVerified: true` only when that session is a fresh emailed code's
  for that address (`codeOf` `emailed`: amr `otp`, five minutes, and
  neither orangecheck's session nor Google's or GitHub's, each told apart
  by `oc_sessions` and `way_sessions`), `false` otherwise. Not asked while
  `codeOf` cannot be read. Once made it is reused: no second ask. An
  account from before gets one at its next sign-in; one asked while
  orangecheck is down, at a sign-in a minute or more later.
  `GET /api/orangecheck?op=status` says `made: {did, at}`, which Settings
  shows. `ways check` proves each of these against a stand-in Connect.
  Deleting
  an account Connect was asked for calls `connectDelete` first (`unprovision`).
  A person can always delete their account (site-attest's L1): orangecheck
  refusing for good (`holds_earnings`, `not_deletable`) deletes ours anyway
  and the answer says theirs stays at ochk.app (`orangecheck: {kept, said}`,
  shown on /settings). It is an allow-list in Brickworks' own `unprovision`
  (site-attest): only `unknown_user`, `deleted`, `detached`,
  `already_deleted`, `holds_earnings` and `not_deletable` let the deletion
  go. An outage (`unavailable`, `rate_limited`, a network failure, a throw)
  holds it, 503 "try again in a minute"; anything else (no Connect key, a
  unit's preview, nothing asked; `invalid_api_key`; `bad_request`; any
  answer not named) is Brickworks' setup fault (orangecheck's final
  ruling): 503 "Deleting is paused while Brickworks fixes a setup problem.
  Nothing has been deleted." The canary's (d) hears of a key problem by the
  next morning. An account Connect never made one for asks
  orangecheck nothing, and is deleted whatever Connect's state. An account
  deleted while Connect is still asked (orangecheck's L2, oc237): deleting
  marks the account leaving as it reads it (`oc_connect_leaving`, writing a
  row of the mark alone when there is none, `asked_at` `-infinity`, which
  `oc_connected_of` answers null, so a first tick that starts meanwhile is
  caught too: site-attest's race), provision keeps the answer only while
  there is a row and no mark of the last 15 minutes (`oc_connect_kept`), and
  otherwise deletes what orangecheck made at once (`unprovision`), answering
  `{made: false, reason: "account_leaving"}`. A mark is never lifted, only
  lapses, so a failed deletion cannot unmark another of the same account
  going on (site-attest's R1) (`supabase/orangecheck_connect_leaving.sql`).
- `claim your orangecheck account`, `POST /api/account?op=claim`
  (claimlink, 2026-12-05; `api/_oc.js` `claimLink`, me-client 0.68
  `connectClaimLink`; `web/settings.js` `#oc-made`, `#oc-claim`): where
  `GET /api/orangecheck?op=status` says `connect: true` and `made: {did}`,
  Settings › orangecheck shows "Your orangecheck account" ("Brickworks
  made it for you when you signed in", no `did`: nobody needs one to read),
  one line on what claiming means and **Claim your orangecheck account**
  (44 px), with orangecheck's tile 20 px before its words as Link
  orangecheck has it (`web/oc-mark-tile.svg`, the same mark 0.4.0 tile
  `tools/web/vendor_orangecheck.sh` writes; drawn by the page, as Claim is
  no sign-in). Nothing at all without a Connect key, or for an account Connect
  made none for. A press with no code of the last five minutes asks for one
  (the same `#oc-code` form as Link and Unlink: the server's `stepUp`, 403
  `fresh: false`), and its Confirm goes straight on: one press either way.
  The press (Claim when fresh, else Confirm or the code's last digit)
  opens `about:blank` in a new tab at once (so no popup blocker stops it),
  asks `POST /api/account?op=claim` (no-store) for one link, and sends that
  tab to it (`https://ochk.app/connect/claim#t=…`, works once, 15 minutes);
  a wrong code or any refusal closes the tab and says why. A blocked tab
  gets the link as an **Open orangecheck** button beside Claim
  (`#oc-claim-open`), gone once pressed or at the next Claim, never
  logged or kept. Refused in words, each tried by
  `orangecheck check` against a stand-in Connect: no key 404, a test
  account (without `OC_CONNECT_TEST_ACCOUNTS=1`, or on any deployment) 403,
  an orangecheck-only account 409, none made 404, `already_claimed` 409
  `claimed` and `unknown_user` 410 `gone` (the button, the line on claiming
  and "Until you claim it…" go; the status line says which), `rate_limited`
  or `unavailable` (a network failure or a timeout too) 503 "Try again in a
  minute", anything else (me-client throwing at a caller's mistake
  included) 500, said as Brickworks' fault. The link is never logged, kept or put in an
  error; only the caller's own `user_id` is ever sent. Pictures of every
  state: `node tools/web/docs_shots_flow.mjs --root=<site>
  --manifest=bench/results/claimlink-2026-12-05/claim_shots.json`.
- `sign in with google`, `sign in with github` (signin3, 2026-11-24, and
  signinreview's fixes; `api/_ways.js`, through `api/otp.js`
  `?op=way_start|way_back|way_take|way_app|way_bind`
  and the routes `/auth/google|github` and `/auth/callback/google|github`,
  tools/deploy.sh and the relay alike): Brickworks is each one's OAuth client
  itself, by the authorization code with PKCE (S256), since Supabase's own
  providers cannot make an account while sign-up is off.
  `/auth/<name>?then=&take=` (take: the S256 challenge of a verifier the
  page made and keeps in localStorage `bw_way_takes`, `web/account.js`
  `wayLink`; none, and it goes to `failed=again`) 302s to Google (`openid email`, a nonce, `prompt=select_account`) or GitHub
  (`user:email`) with `GOOGLE_|GITHUB_CLIENT_ID`, the deployment's own
  `/auth/callback/<name>`, a fresh state and the challenge; state, verifier,
  nonce and then ride a sealed cookie (AES-256-GCM, a key from
  `SUPABASE_SECRET_KEY` per purpose: start, take, app, bind, so none opens
  as another; HttpOnly, SameSite=Lax, its callback's path, 600 s).
  The callback trades the code with the verifier and the client secret, takes
  only a verified, plain ASCII address (Google's ID token: its issuer,
  audience, nonce and expiry, and only a Gmail address or a Workspace one
  whose `hd` is its domain, `googleVouches`, else `failed=vouch`; GitHub's
  primary verified address, never a noreply one, and its numeric id, its
  token revoked after), makes the account by the admin API when the address
  has none, mints a session for it (`api/_minted.js` `mintedSession`, as
  orangecheck's), and keeps it as the way's or ends it in one step
  (`way_signed_in`, `supabase/way_links.sql`, signin4: a lock on the account
  and the way, so an Unlink at the same moment waits or is waited for;
  `way_links` "off" ends it, `failed=unlinked`; GitHub's kept id, or a new
  account's to keep, else `failed=confirm`), and 302s to `/profile?then=&with=&take=` with the
  session sealed in a 120 s cookie for `/api/otp` alone, which
  `web/profile.js` takes (`takeWay`) with the verifier of take, once (its id
  spent in `oc_spent`), asks the age if due, and goes on to then (any path
  of this site; `//host` and the like go home). GitHub to an account it has
  not signed in to with that id: no session, `failed=confirm`, its id
  sealed in a 900 s `bw_way_bind` cookie; the dialog asks a code to the
  address, then `?op=way_bind` (a code's session of the last five minutes,
  that account alone, once) keeps GitHub's id (`way_bind`), and GitHub signs it in
  from then on. The owner's address (`MASTER_EMAIL`) is refused
  `failed=code_only` before anything is made or minted (signin4, F8). One
  start, one way back (signin5, SR2): the start's sealed id (`i`) is spent
  at its callback before the provider is asked or anything counted, so its
  cookie sent again is `failed=again`. How often (signin4 F9, signin6;
  `LIMITS`, `COUNTED`, `way_may_try` in `api/_minted.js` `mintedSession`
  `count`): only sign-ins Google or GitHub vouched for, once the way is
  vetted and right before Supabase's verify, 10 per Google or GitHub
  account in 15 minutes, else `failed=often`; a try given back when the
  verify answers 429 or is never reached (no connection), kept when its
  reply is lost (signin7, signreview4 R4-4; `way_try_back`, and
  `reach_words.mjs` in bench/results/signin7-2026-11-26 for which failures
  are which); the verify sent with the person's address
  (`sb-forwarded-for`, `clientAddress`) for Supabase to count by, once the
  project honours it; nothing per network
  (signreview3 R3), and starts and made-up ways back count nothing, so no
  visitor can lock a shared network out. Handed over (`?op=way_take`) only
  while its session is there as the way's (`standingOf`), else 410. Refused
  (`failed=again|denied|unverified|vouch|confirm|unlinked|off|busy|code_only|often|failed`)
  it lands on the dialog with words for why (`wayFailed`). The desktop app:
  `Account.sign_in_with_way` with `OrangecheckSignIn.way` opens
  `/auth/<name>?app=<loopback>&state&code_challenge` in the browser; the
  callback answers the loopback with a code sealed for that challenge, which
  `?op=way_app` opens for its verifier alone, once; `confirm` and `vouch`
  are said in the app's words. Buttons (`#way-google`,
  `#way-github`, app `signin_google`, `signin_github`) only where
  `/api/account` `ways` says so: keys in Vercel and the console's switch not
  off. `ways check` (`tools/web/ways_check.mjs` against
  `relay_server.mjs --ways-stand-in`, which stands in for both providers'
  token and address calls and for Connect, with its own key and
  `OC_CONNECT_TEST_ACCOUNTS=1`, since its accounts are test accounts and
  none reaches orangecheck) and `ways browser flow`
  (`tools/web/ways_flow.mjs`, the same relay: its contexts send
  `x-ways-who`, so the relay sends their sign-ins to the stand-in's own
  provider page, `/__ways/authorize/<way>`, never Google's or GitHub's, and
  `tools/web/browser.mjs` `NO_PROVIDERS` makes both hosts unresolvable in
  the flows' Chromium; its 10 counts 0 requests to either and proves an
  escape fails, signin5 SR4) prove it at
  1280 and 390 (each sign-in from a network of its own, `x-forwarded-for`:
  the limits count across runs and relays; ways_check 10-13 prove the
  owner's refusal, an Unlink racing a first sign-in 20 times, the
  limits with a second person signing in meanwhile, 40 starts and one start
  replayed 11 times locking no one out, and a connection a GitHub session
  approved ended by its Unlink); `ways app probe` (`src/dev/ways_app_probe.gd`, the same
  relay) drives the desktop's form, its listener and `?op=way_app` round trip
  headless. A real round trip needs the owner's clients (the console's
  steps).
- `how you sign in` (signin3; `web/settings.js` `ways`, `#ways-part`,
  `GET|POST /api/otp?op=ways`): Settings lists a code to the address
  (always), Google and GitHub as `on` (signed in with it), `off` (Unlink:
  `way_set`, `supabase/way_links.sql`, in one step: `way_links` "off",
  which the callback refuses, GitHub's id dropped, and every session the
  way started ended with its refresh token, and every AI app's connection
  a session of the way approved, its codes too (signin6,
  `supabase/approving_session.sql`, `DESIGN.txt` in
  bench/results/signin6-2026-11-25): a code names the session that
  approved it (`oauth_codes.session_id`, a key of `auth.sessions`, so a
  code for a session gone is refused at approve, 401, and deleted with
  it), and `/oauth/token` trades it only through `oauth_code_grant`, which
  under the way's lock asks whether that session is there, the account's,
  and its way on, and writes the connection and its tokens in that step,
  or nothing (400): never taken for a code's when nothing says what it is.
  `tests/test_oauth_clients.py`; Settings
  redraws its connections; this one too,
  when it was one: `signed_out`, and the page signs out and asks for a code) or `never`
  (`way_links_of`); Link again lifts it, and only an `off` row (a way
  signing in already is left as it is). Link again passes the one rule
  (signin7, `api/_oc.js` `stepUp`: the session read live and a code of the
  last five minutes, else 403 `fresh: false`, and Settings sends a code and
  shows `#ways-code`, then "Thank you. Now press Link again."); Unlink reads
  the session live alone (a session gone is 401). Both tell the address
  (`tell`, a Resend test address "dry"). An orangecheck-only account gets
  409. The owner's account is offered neither. Settings'
  orangecheck part says when Connect made the account.
- `the console's sign-in switches` (signin3; `/admin#switches` "Sign in with
  Google and GitHub", `web/admin-switches.js` `drawWays`, `GET
  /api/admin?op=switches` `ways`, `POST /api/admin?op=sign_in_switch {with,
  on}` into `site_settings` `sign_in_google|sign_in_github` per scope,
  audited `setting`): each one's keys by whether they are here, its state,
  Turn it on/off (on refused without keys, 409; either refused 403 `fresh:
  false` without a code of the last five minutes, signin7), and five steps for the
  owner to make the client and paste its keys into Vercel, hidden once on.
  The four variables are listed in Deployment variables.
- `sign in with orangecheck on the desktop` (2026-10-24, oc237;
  `src/account/orangecheck_sign_in.gd`, `Account.sign_in_with_orangecheck`,
  `api/orangecheck.js` POST `?op=native`, `api/_oc.js` `tradeCode`): the
  desktop's sign-in screen shows the same button (`signin_orangecheck`) only
  where `/api/account` says `orangecheck.native = {project, auth,
  audience}` (`nativeOffered`: `NATIVE_FOR_EVERYONE`, on since m167, and
  wherever orangecheck takes a token, so never on a deployment without the
  project's keys, as a unit's preview). A press listens on `127.0.0.1` at any free
  port, opens `<auth>/native/authorize` in the person's browser with an S256
  challenge, `state` and the loopback redirect (`Account.opens_browser`
  false in a probe, which reads `orangecheck_link`), and the form's note
  says to finish in the browser; the browser comes back to
  `/oc/callback?code&state` ("Back to Brickworks to finish signing in"; read
  until the headers end, however the browser splits them, `oc_listener_probe`), the
  app posts `{code, code_verifier, redirect_uri}`, and keeps the session as
  an emailed code's. A second press starts again; an email sign-in stops
  the listener. The server refuses a malformed ask 422 before counting or
  asking anything, counts the network (signin7, signreview4 R4-3:
  `NATIVE_REFUSED`, 10 a quarter hour, `counted` and `givenBack` in
  `api/_minted.js`, `way_try`/`way_try_back` in supabase/way_try_back.sql;
  only a trade that brings a token back is given back, so the eleventh
  call for nothing is 429 in words and orangecheck is not asked), trades with me-client 0.50.0's
  `exchangeNativeCode` (key from configuration, our audience, our list of
  ended sessions), then takes the token as `?op=signin` does
  (`signInWith`): 401 for a spent, expired or mismatched code, another
  audience or no `rh`; 403 with `back_url` for a backed-only rule; 503 for
  an outage or a project that does not offer it. `OC_ISSUER` and
  `OC_ME_ORIGIN` point at orangecheck's test stack off Vercel only
  (`ocHosts`).

Decisions, so they can be changed: the gate is a client gate (the desktop is
open source and runs on the person's machine); the server enforces accounts
where it serves something — the relay. `/api/account`'s `parts_url` stays open
to everyone, because builds already out ask it and the parts bucket is public
anyway. Sessions last until signed out (Supabase's refresh token); there is no
idle timeout.

## How to reach it

```sh
godot --path .                               # signed out: the sign-in screen
set -a; . ./.env; set +a
node tools/web/relay_server.mjs 8790 &       # the deployment's functions, here
BRICKWORKS_API=http://127.0.0.1:8790 godot --path .    # the app against them
godot --headless --path . --script src/dev/sign_in.gd -- you@example.com
godot --headless --path . --script src/dev/sign_in.gd -- --out
```

## How to check it

Offline, in `tools/check.sh` ("sign-in screen"):

```sh
godot --path . --resolution 1400x900 --script src/dev/gate_probe.gd
```

Proves it when: the screen is up saying it cannot reach Brickworks, with Try
again; a click on the model places nothing and `]` changes no colour; let in,
the same click places a brick and the same key picks the next colour; signed
out, the form is back, and drawn as a browser draws it, Sign in with
orangecheck under the email with orangecheck's tile, square and 20 units at
the screen's pixels, 10 from its words, Tab reaching it with its ring drawn,
one quiet line under the ways in, and a 44 px target (`orangecheck.png`). Pictures in `shots/signin/`.

A returning visitor, headless, against a host the probe runs that stands in
for the deployment and Supabase (`/api/account` held unanswered as a slow
start holds it):

```sh
tools/probe.sh renewal_probe
```

Proves it when (19 checks, "renewal probe: all passed"; 13 fail on 77dea6a6,
where the kept session is still being checked, the screen up): a kept session lets them in at once with the screen down, the access
token waits for the renewal and is the renewed one, which is kept; refused,
they are signed out and the screen comes up with the form and "Your sign-in
has ended", the kept session gone; Sign out while it renews waits and revokes
the renewed session; nothing kept, a first visit meets the screen. In a
browser, `account_flow` checks the screen never comes up across a reload, and
the load itself is timed signed in: `serve.py --accounts` says where to sign
in, `load_check.mjs` signs the visitor in (`tools/release/timing_ab.sh` with
`AB_SERVE="--accounts"`).

Against the real functions and Supabase (needs `.env`; makes throwaway accounts
at `delivered+bw…@resend.dev`, Resend's test addresses, and deletes them):

```sh
tools/relay_probe.sh account     # and connector, tabs, tabpair, together, desktop_cloud
set -a; . ./.env; set +a; node tools/web/relay_server.mjs 8790 &
BRICKWORKS_API=http://127.0.0.1:8790 godot --path . --resolution 1400x900 --script src/dev/gate_probe.gd -- live
```

`tools/relay_probe.sh NAME` runs one of the relay's probes (those
`tools/suite/out.txt` keeps out for want of it) on a relay of its own: a free
port, `.env`'s keys (the main checkout's from a worktree), the address handed
as that probe's header takes it, the live database's lock held, the relay
stopped after. Run with no relay, or with `--` for a port, `connector_probe`
fails every check for the setup, and was read as the code's twice
(2026-11-03); `tools/probe.sh` now drops a `--` before its ARGS, which it puts
there itself.

`account_probe` ends "signing in works from the app's side" (26 checks: a
malformed address refused in words, a code sent, a wrong code refused in words,
the minted code signs in, only the refresh token kept, `/api/account` with and
without the token, the desktop offered orangecheck exactly where it takes a
token (off on a relay without the project's keys, on with them), `/api/admin`
404 to them and 401 to nobody, a restart renews,
offline stays signed in and says so, a session revoked elsewhere is refused and
forgotten, the sixth code in a row refused). `gate_probe -- live` shows Sign
in with orangecheck exactly as the deployment offers it, types the
address, presses Email me a code, types a wrong code then the minted one, signs
in, opens Account and signs out, with pictures `shots/signin/1_form.png` to
`6_signed_out.png`. `connector_probe` covers the relay's half.

Sign in with orangecheck, the server against the real database with only
orangecheck stood in for (tokens signed here with a key served as ochk.io's;
its rule and list answered here; every account it makes deleted after; about
40 s; Supabase limits redemptions per address, so give it five minutes
between runs):

```sh
set -a; . ./.env; set +a; node tools/web/orangecheck_check.mjs
BW_BYPASS=$VERCEL_BYPASS node tools/web/oc_flow.mjs --url=<deployment> --out=shots/oc
node tools/web/oc_echo_check.mjs
```

How often orangecheck signs in (signin5, signreview2 SR3: each sign-in
spends one of Supabase's verifies from the server's address; signin6: by
orangecheck id alone, never by network): `orangecheck counts check` drives
`api/orangecheck.js`'s own handler against the real counter (`way_may_try`
under `COUNTED.orangecheck`, in `api/_minted.js` right before the verify),
with orangecheck's token check, the account, its link and the verify
stood in for, so nothing is made or minted (about 10 s):

```sh
set -a; . ./.env; set +a; node --experimental-test-module-mocks tools/web/oc_often_check.mjs
```

It ends "all passed": one orangecheck id 10 times in 15 minutes from 10
networks, then refused in words (429) with no verify asked; another id
goes; 40 tokens that are not one from one network ask nothing of the
database and a real sign-in there goes; 25 ids from one IPv6 /64 and 25
from one IPv4 address all go.

`oc_echo_check` needs no .env and reaches nothing off this machine (about
10 s): this checkout's button on one local address, orangecheck's window
stood in for on another. It ends "all passed": asked by the window it
opened, the button says the nonce back; asked from a frame inside that
window, or by that window once it is at another address, it says nothing.

`orangecheck_check` ends "N passed, 0 failed" (163 since oc237; a sign-in
turned away by Supabase's redemption limit is tried again after 11 s. A
first sign-in is a new
account at a random address whose session `/api/account` takes; the token
ended at orangecheck and never in the answer; refused a second time, here and
on another instance; the same did is the same account; no `rh`, another
audience, none, another key, another issuer, expired, no or a malformed did,
nothing, junk and `alg: none` all refused in words; a session ended
everywhere refused, one started after the cutoff let in; no list, no rule, no
secret or no audience: nobody signs in; a backed-only rule refuses an unbacked
account with `back_url`; two first sign-ins at once make one account and
leave none over; three at once all get in; an orangecheck account is not
deleted by its made-up address or somebody else's sign-in, is by a fresh one of
its own, which is then spent, and signing in again makes a new one; linking
from an email account (told, marked, a second id or another's refused), the
linked id signing in to it, a session orangecheck started never fresh enough
to unlink, reading but not writing while the list is down, ended everywhere
and not renewable while the email session goes on, unlinking ending what the
id started, an orangecheck account unable to link or unlink, a Claude
connection it approved waiting while the list is down and ended with it;
orangecheck's review, each failing case: a password set from an
orangecheck sign-in refused at Supabase, none signing in, the account's
other session not signed out, an address change refused, both sessions 401
after Sign out everywhere, and the same refusal for an account with its own
email (H1); a new person signing in by a code asked for twice, again, and a
test account by its password, as before; the catalogue holding nothing in
public for anon, authenticated or PUBLIC (`client_exposure()`), and PostgREST
refusing every table and function to an emailed-code session and to anon
(N1); a public sign-up with a password giving `/api` no session (N2; that
Supabase refuses it, and that sign-up is off, is `signup check`'s); a second
factor refused; a new person signing in by a code from `api/otp.js` itself
(its mail caught, never sent), as Supabase is now and with `generate_link`
making no account, as once sign-up is off; an
unlink racing a sign-in leaves no session (409), and a binding whose did
is gone is ended (M1); an unmarked account's session carries the mark
(L1); a connection approved in an orangecheck sign-in made while it
stands, then unlinking ends that sign-in and takes its codes (their rows
gone with the session) and its connection, so neither is exchanged nor
renewed after (L2); deleting from an
orangecheck sign-in asks for a fresh code (L4); production's one audience;
keys unreadable 503; a `{min_sats, min_days}` rule letting a backed account
in; `/api/account`'s offer; 25 tries that are not a token from one
address, each 401 and never 429 (nothing is counted before the token checks out);
step 4: a sign-in's handle kept, a merged did signing in to the account
the old one had and only that, the old did's session ended, handles naming
nobody or two accounts, more than 16, a linked then unlinked did; Connect
(asked as a sign-in's first word with /api/account asks it, since
signin3) without its key, without a sign-in, asked once with consent, the
address and the key and not again, orangecheck down (not asked again
within the minute) or never answering, never for an
account with orangecheck, deletion held while orangecheck is down and
calling `connectDelete` when it can, deleted anyway with orangecheck's kept
said when it refuses for good (`holds_earnings`, `not_deletable`), paused
(503, in its words, nothing deleted) without the key (no call), with a key
orangecheck does not know or on `bad_request`, held on a reason nobody
knows, and `unprovision` given 14 answers straight, past me-client's
mapping, deleting on the six it allows alone; an account Connect never
made one for deleted with orangecheck down or no key, 0 calls; the address
sent as verified for a fresh emailed code's session, and as unchecked
(`email_verified: false`) for a password's or a code's past five minutes,
and nothing for an orangecheck session's, which is answered
`has_orangecheck`; oc237: Connect's L2, an account deleted whole, or only
marked as going, while orangecheck was making it one leaving no orangecheck
account behind, site-attest's race in its four steps (the mark before any
row, a first sign-in's ask, the answer, the account gone) leaving none either, nor
site-attest's R1 and R1b (two deletions at once, one failing while the other
goes on, a tick between), an account that never ticked reading as never asked
after a deletion that failed past its mark, and a tick within 15 minutes of a
held deletion deleting what it makes (`account_leaving`), with
`supabase/orangecheck_connect_leaving.sql`'s two functions answered in the
check over the real rows until the file as it is now is applied (it says so;
that the mark lapses is the dry run's); the desktop's
`?op=native` against a stand-in token endpoint: not offered without the
project's keys, offered with them (`/api/account`'s `native`, and in
production ochk.io and `https://brickworks.diy` whatever a test stack is
named there), a code signing in a new account
traded once with the configured key (never the app's) and never redirected,
its token ended and spent (`?op=signin` with it 409), the same id signing in
to the same account from the app and the window, and a code used twice, a
wrong verifier and the right one after, another `redirect_uri`, a token for
another audience (no account made) or without `rh`, each 401; six malformed
asks 422 with nothing asked; orangecheck down 503; GET 405; site-attest: a
token whose own id orangecheck ended before sign-in refused at the exchange,
401, from the window and the app, while one of the same `rh` with another id
gets in, and our own revoke of the token after the exchange signs nobody out,
since the requests after ask the list without the id).
`oc_flow` (a preview check, `oc`) needs no orangecheck account: drawn
for everybody with nothing on the address, the dialog at 390 and 1280 in
both themes with orangecheck's button (its mark, its stylesheet from this
origin, the height and type of Email me a code) and, with no box, the line
that signing in without orangecheck also makes the orangecheck account; the window opened at me.ochk.io and closed
(said in orangecheck's words), a blocked one too, or on a unit's preview (no
signing secret) the button saying it is unavailable, the files served, the
headers, the server's refusals, the desktop offered orangecheck exactly where
it takes a token (ochk.io, the project and the audience, a made-up code 422;
on a unit's preview nothing, `?op=native` 503), Link orangecheck on /settings orangecheck's
button; then a sign-in by code with no box, the page asking nothing of
orangecheck itself, `?op=connect` 405, and an account Connect was asked
for deleted only once orangecheck has answered (on a unit's preview, with no key, paused: 503,
nothing deleted).
A finished sign-in through orangecheck's real window, and Connect for real
(`--connect` alone), run only on brickworks.diy (`tools/web/oc_live_flow.mjs`).

The desktop's sign-in, end to end on orangecheck's test stack (never the live
project; local only, no deployment has a test key; about 2 minutes; a
throwaway orangecheck account each run, written to `--keys` for orangecheck
to purge, and the Brickworks account it makes deleted at the end):

```sh
npm install --prefix /tmp/bip322 @orangecheck/bip322@1.1.2     # once
set -a; . ./.env; set +a
BIP322_MODULE=/tmp/bip322/node_modules/@orangecheck/bip322/dist/index.mjs \
OC_TEST_SECRET_FILE=<the test project's signing secret, from orangecheck> \
  node tools/web/oc_native_flow.mjs --keys=oc_throwaways.txt
```

It runs `relay_server.mjs` at 8790 and 9051 with the test key and the test
hosts, then `tools/probe.sh oc_native_probe` headless with
`BRICKWORKS_API=http://127.0.0.1:8790`, and opens the link the probe prints
in Chromium with the throwaway's session, pressing Continue. Proves it when it
ends "8 passed, 0 failed": the probe's 12 checks (offered, the link's project,
S256 and loopback redirect, a second press starting again, the note, signed in
at a made-up address, the listener gone, the refresh token kept and not the
access token, `/api/account` signed in, signed out) and, as the app from Node,
the same id signing in to that account, then a code used twice, a wrong
verifier and the right one after it, another `redirect_uri`, and a code traded
by a server at another origin, each 401. With `--url=https://brickworks.diy`
(since m167) the same against production: orangecheck's live project at
ochk.io as `/api/account` offers it, no servers here and no secret, every
case but another audience.

The listener alone, headless and in the suite (`tools/probe.sh
oc_listener_probe`, a few seconds): another path or state 404 while it waits
on, a request line and then headers split across two writes read whole (200,
the code, a 43-letter verifier and the redirect; a no is `access_denied`), and
a cancel answered once. Proves it when it ends "all passed" (8 checks).

Claude's sign-in, every endpoint as claude.ai and Claude Code use it, and every
refusal (same server; a throwaway account, deleted at the end; about 90 s, 31 of
them waiting out the refresh grace):

```sh
node tools/web/oauth_probe.mjs --url=http://127.0.0.1:8790
BW_BYPASS=$VERCEL_BYPASS node tools/web/oauth_probe.mjs --url=<deployment>
```

Proves it when it ends "Claude can sign in to Brickworks, and nothing else can"
(72 checks, 74 on a deployment): the 401 and its pointer, both metadata documents and their path
variants, `/oauth/authorize` serving the page (on a deployment: no COOP, not
frameable); Claude by its published document — told "Claude, claude.ai", no code
without a session, a code with state and `iss`, a wrong verifier refused and the
code spent by it, another `redirect_uri` refused, tokens form-encoded, a code
twice refused; the token at the MCP address (initialize, the app's tool list
with no tab, a call told no tab is open, a made-up token 401 `invalid_token`); a
call routed to this account's tab and not another account's; refresh rotation,
a retry inside the grace, another client's refresh refused; Claude Code on a
random loopback port, an undeclared path refused; registration and what it
refuses (`javascript:`, plain http elsewhere, a fragment, none), no PKCE and
`plain` sent back `invalid_request`, another resource `invalid_target`, an
unknown client refused, a secret client refused without its secret and served
with it; Cancel `access_denied`; a second connection from the same account
(`op=remembered`) given a code at once that trades for tokens, while nobody
signed in gets 401, another account, a client registered as "Claude" at
Claude's return address, and Claude Code on another port are asked; the
connections listed for the account only, `before` false for a new account and
another; revocation ending a connection and what was allowed with it;
Disconnect ending the rest at once, and the next connection asked again, with
`before` still true and kept beside the record's own `provider`; a refresh token replayed after the grace ending its
connection.

Every assistant's sign-in as its maker documents it, what each is called on
the page, in Account and on a call into a tab, and refresh past the grace (same
server; a throwaway account; about 75 s, 32 of them the grace; reads the
clients' published documents):

```sh
tools/release/live_db.sh you node tools/web/clients_check.mjs --url=http://127.0.0.1:8790
BW_BYPASS=$VERCEL_BYPASS node tools/web/clients_check.mjs --url=<deployment>
```

Proves it when it ends "Every assistant signs in, is named by what was checked,
and stays connected as it should".

That nobody can make an account at an address they cannot read (Supabase
itself, so any deployment; a few seconds; throwaway accounts at Resend test
addresses, deleted and checked gone):

```sh
node tools/web/signup_check.mjs --url=https://brickworks.diy
```

Proves it when it ends "all ok" (14 checks, 16 with `--url`): the public
settings say sign-up off, confirmation on, no way in but email; a password
sign-up, the public `/otp` asked to make an account, an anonymous and a wallet sign-in
each refused with no account left; and still a first sign-in by a minted code
(taken as signed in and asked its age), a returning one reaching the same
account, and an admin-made account signing in by its password.

The sign-in canary, the cron's three checks (Supabase itself; ~5 s from here,
~10 s more with `--route`; throwaway accounts at Resend test addresses,
deleted; one code mailed to one, through Resend where the key is):

```sh
node tools/web/canary_check.mjs --url=https://brickworks.diy           # from here, and the site asked of (c)'s session
node tools/web/canary_check.mjs --url=<deployment> --route             # and the deployment's own run (preview check canary)
node tools/web/canary_check.mjs --stand-in                             # the canary itself, no network
```

Proves it when it ends "all ok" (13 checks, 14 with `--url`, 29 with `--route`): (a), (b)
and (c) as above, each step's answer in brackets, and no canary account left
in Supabase; with `--route` the route refusing a call without the secret, the
deployment's run all held and recorded, and how its mail went. `--stand-in`
(57 checks) runs the route against `tools/web/canary_stand_in.mjs`, a
Supabase and Resend in memory: sign-up open fails (a) and (b), an unconfirmed
password signing in (b), the code refused and TOTP on (c), an undeletable
account `gone`, Connect not knowing the key (d), with one ask of Connect for a
made-up user each run, all at once with Resend down and the record unwritable (a),
(b), (c); each the owner's mail attempted once naming each failed step and
what it got (caught), the run recorded; right, it passes with no mail, and a
cut-off run's account is deleted while another run's and one only named
alike are not. The last runs: `select at, ok, host, mailed, checks from
public.canary_runs order by at desc limit 7`.

The whole of it in a real browser, on a deployment (a throwaway account, deleted
at the end; one email to a Resend test address; about four minutes):

```sh
BW_BYPASS=$VERCEL_BYPASS node tools/web/oauth_flow.mjs --url=<deployment>/app --out=shots/oauth
```

Proves it when it ends "connecting Claude works on this deployment": Connect
Claude opens exactly claude.ai's install link with the deployment's address and
puts the address on the clipboard, and the panel waits; then, as claude.ai: the
401 and its metadata, Brickworks' page in the same browser already signed in
(the app's session) asking once and naming claude.ai, Allow arriving at
claude.ai's callback (stood in for; nothing reaches claude.ai) with code, state
and `iss`, tokens; the panel saying "Connected to Claude" by itself and Connect
giving way to Disconnect; initialize, the tool list and a search answered by the
tab, and a design built with the tab's frames stopped (out of view); claude.ai
connecting again sent straight back with a code, the question not put (this
account allowed it already), and that code traded; then a second browser not
signed in — address, Email me a code (really sent), a wrong code refused, the
minted code, and nothing more asked — whose token builds in the first
browser's tab; Account listing the connection and Disconnect Claude refusing
all three tokens at once; Connect Claude then opening Add custom connector
filled in still, from Account and from the assistant's panel, the account
having had Claude, and **Already in your Claude? Open your connectors** beside
it opening Claude's list (`https://claude.ai/customize/connectors`); then
claude.ai connecting after that asked the question again, and Allow connecting
it. Before Claude is connected, the panel's **Claude Code** link puts the
`claude mcp add` command on the clipboard in one click. Pictures
`1_before_connect.png` to `11_asked_again.png` (`2a_claude_code_copied`,
`10c_already_in_claude`).

The review sign-in, in a real browser (a throwaway review account, deleted at
the end; no mail; under a minute):

```sh
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/review_flow.mjs --url=<deployment> --out=shots/review_flow
```

Proves it when it ends "review_flow: all ok", at 1280 and 390 px: `/review`
answers 200 with the sign-in and `noindex, nofollow`; another address is
refused in words with nothing kept; a wrong password is refused in words; the
right one shows "Signed in as" the address and the steps, keeps
`brickworks.session` with the account's id, and `/api/account` takes the
access token; a reload shows the steps at once and Sign out clears the
session; no script errors; the account gone. Pictures `<width>_1_sign_in.png`,
`_2_refused`, `_3_signed_in`.

On a deployment, in a real browser (needs `.env` sourced; `BW_BYPASS` for a
preview):

```sh
BW_BYPASS=$VERCEL_BYPASS node tools/web/account_flow.mjs --url=<deployment>/app --out=shots/account
```

Proves it when it ends "signing in works on this deployment": the screen on a
first visit with only the form pressable, clicks and keys changing nothing
behind it, an address that is not one held back, Email me a code moving on (the
deployment really sends it, to a Resend test address), a wrong code refused, the
minted code signing in, the session kept in the browser, a reload still signed
in, `/admin` refusing the account, Account then Sign out bringing the
screen back with the session gone, and no security-policy refusals; then the
throwaway shares a model with a clip and a list shared by its link alone
(opening by the link, 200) and deletes its account: the clip gone from
storage, the list's row gone from `model_collections` and its link a 404
(lists2a). `--master`
also signs the owner's account in (no email sent) and checks the admin page
lists the accounts.

`account_flow` (in the app) and `people_flow` (on the site) answer the age question
13 or over when it is asked (once
`supabase/trust.sql` is applied). `tools/web/session.mjs` `mintSession` answers
it 13 or over for every account it signs in but `MASTER_EMAIL`'s (in the
database, and in a local stand-in named by `BW_STAND_IN`), so flows that list
or make a profile are not stopped by it; `{ age: false }` leaves it to be
asked, as `age_flow` does.

Every other browser flow here starts signed in: `tools/web/browser.mjs` mints a
session of the test account (`delivered+brickworks-tests@resend.dev`,
`BW_TEST_EMAIL` for another) per context and puts it where the app keeps one,
once, so a reload finds the renewed one. Without `.env` sourced the pages start
signed out and say so.

`mintSession` signs a Resend test address in by password, not by a code
(2026-10-23): the account made by the admin API with a password worked out from
`SUPABASE_SECRET_KEY`, then `/auth/v1/token?grant_type=password`, which counts
against the token limit (shared with renewals) rather than verify's (30 in five
minutes, which m156's battery spent). An address that has an account made some
other way (by a code, or by the dialog earlier in the flow) and every other
address, `MASTER_EMAIL`'s above all, is still signed in by its code, and no
password is put on it. On a 429 it waits and asks again, about two minutes in
all, saying so. The flows about the sign-in itself (`account_flow`,
`people_flow`'s visitor, `first_steps`' dialog, `oauth_flow`'s authorize page)
type a minted code (`mintCode`) and so still drive the real `/auth/v1/verify`.

- `the month's challenge in the studio` (challengestudio, 2026-11-23;
  `src/ui/challenge_line.gd` `ChallengeLine`, made by `Main._make_challenge_line`
  2.5 s after start, never in a probe's run unless its own `SharedModels`
  answers): `GET /api/people?op=challenge_rules` (`api/_challenges.js
  challengeRules`, the set's lots as kept by `challenge_set_lots`,
  `supabase/challenge_studio.sql`) read at the edge by
  `ChallengeRules.rules_in`. A line of the bell's list (`Notices`, id
  `challenge`, `ChallengeLine.listed`) while a challenge is open, at every
  start, unread only the first time this machine is told of it (the line's
  `where` file, section `told`), its words said again as the days left and
  the rules kept change; its Rules (Brief for a quick build) a press away
  (`reveal()`), never a line standing over the model at every start (the
  lead, 12-06); a probe of the line sets `Main.challenge_line_stands`
  (`ChallengeLine.stands`), and `challenge_line_probe`'s step 7 checks the
  bell's line. The probe's server holds the line's ask until the probe has
  made the rules from the house (`FakeShared.holding`): the line asks 2.5 s
  after the start, on a busy box before the house was read, and was told there
  was none ("the line is made and shown (0 asked)", apphunt2). The same
  challenge told with other rules ticks the model again (`ChallengeLine.tell`:
  it ticked only when the model changed, and kept the old rules' verdict). In the studio's frame (Full and Simple on a desktop) the
  line is held in a BwPanel dialog, "This month's challenge" (apphunt,
  12-07: the frame keeps the strip down, so revealed it was in no place);
  its x and Escape close it and the bell lists it again; the docs'
  challenge-bell and challenge-studio pictures press the bell and Rules. On
  a phone, revealed, one line in the notices strip, its name, days left and
  "N of M rules kept"; pressed, each rule ticked (`rows`: ok, no, unknown),
  the model framed again into the room under the opened strip where it lay
  under it, and back into the whole room as it shuts
  (`Main._frame_for_chips_soon`; apphunt3: the house's roof under the rules at
  390), with what to change, Test it (the four tests,
  `SharedPages.attach_tested`), Publish to enter, See the challenge; x
  hides it for that challenge, off the bell's list too. Ticked at most once a second as the model
  changes, from `ModelStore.text_for_rules` (the text a publish sends),
  read by `ChallengeRules.read`, a port of `api/share.js` `checkModel` and
  `api/_owned.js` `keyed`/`spelled`, on a worker over 120 KB. A copy of
  this week's quick build names the quick build instead, once its brief is
  read. Proven equal to the site's `challenge_check` by
  `challenge_rules_probe` on `tools/challenge_rules_check.mjs`'s fixtures
  (the port, on the same stored files), then by `challenge_rules_check
  --studio` (the site's check of the very texts and findings the studio
  would publish, in a rolled-back transaction).
  `page_state()` and `controls_by_name()` (`challenge_line`,
  `challenge_hide`, `challenge_test`, `challenge_publish`, `challenge_page`).
  As commands too (polish6, 12-09; uxaudit5: Find a command had nothing for
  "challenge"): Tools › This month's challenge… (`challenge`, `Main.open_challenge`
  then `ChallengeLine.open_now`: its rules shown, even after x hid it for this
  challenge) and Enter the challenge… (`challenge_enter`, Share), both greyed
  while `Main.challenge_about()` is {}; Find a command finds them by
  "challenge", "contest" or "competition". Proven by `polish6_probe`
  (windowed, a stand-in `SharedModels` with Microscale open).
- `Enter from Share` (`src/ui/share_panel.gd`): `share_enter` ("Enter
  <title>") and `share_way` in the foot over Publish, never scrolled out of
  sight (apphunt3: in the form a 390 phone had it at y 899), while the line's rules pass
  (`ChallengeLine.passes`, a Tested not known counted as passing);
  `publish_and_enter` lists it with the name, publishes, then `POST
  ?op=enter {model, way}`; `page_state` `enter_shown`, `enter_text`,
  `enter_disabled`, `enter_line`, `enter_said`, `entry`
  (`?op=challenge_entry`).

## Gotchas

- **Never ask `/api/otp` for a real person's address as a check.** It emails
  them. Use `delivered+…@resend.dev`.
- **Mail goes out from the borrowed sender** until brickworks.diy is verified
  at Resend: `EMAIL_FROM` is refused with 403 and `EMAIL_FROM_FALLBACK` (another
  product's domain) is used. Verifying needs a Resend key with domain access
  and DNS records at the registrar, both the owner's; the key in `.env` is
  send-only. The admin page says when this is happening.
- **Minting a code replaces the one emailed.** `generate_link` leaves one
  live code per address, so a test that presses Email me a code and then mints
  must type the minted one.
- **A refresh token works once.** Renewing replaces it, and after about ten
  seconds the old one is refused (and may end the session). Two runs renewing
  the same kept session end it; that is why probes and command-line runs do not
  keep one (`Account.keeps`), and why a browser test's injected session is put
  in only when the browser has none.
- **The session is in `localStorage` on the web, not `user://`.** A `user://`
  write reaches the browser's storage only seconds later (see
  `ModelStore.stored`), and a reload in between lost the sign-in.
- **A preview's `check.mjs` sends the bypass as a header on every request**,
  Supabase's included. Measured 2026-10-11: renewal still works under it
  (`signed_in`, not `offline`, no failed requests). If renewing ever fails
  only on previews, look there first.
