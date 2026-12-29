# The site's design system

brickworks.diy draws every control one way, from `web/site.css`. The owner
found it did not (2026-10-19): the age question's month was the browser's
bare dropdown, small and unstyled beside a full-size year box. Each unit
had copied the control styles it needed into its own page or into
`web/directory.css`, with small differences, and whatever a copy missed
the browser drew.

**The rule: use a component, do not copy one.** A page lays controls out
(a width, `flex: 1`, a gap); it does not restyle them. A control the system
lacks goes into `site.css` and this page, in the same commit.

This is the website only. The app (src/ui/) has its own look and is not
part of it.

**And one site, not fourteen pages (2026-10-20).** The owner: "the main nav
has too many links… the entirety of the cohesive site". Each page had its
own copy of the header (seven links) and footer (eight different ones), and
sized its own titles, from 26 to 74 px. Now:

- **The shell.** One header and one footer, written once in
  `web/_shell.html`. `python3 tools/site_shell.py` writes them into every
  page of web/ that has a site header, marking the link to the page itself
  (`aria-current`); `tests/test_site_shell.py` fails when a page's copy
  differs, or the header has more than four things. The server's pages
  (/m/, /u/, /c/) take theirs from web/gallery.html (api/_directory.js
  `siteChrome`). Edit `_shell.html`, then run the script; never a page's
  copy. The header (landing, 2026-11-22, the owner: the forum and the
  gallery "available immediately upon landing"): Gallery · Talk ·
  Challenges · Docs in the middle; Plans, a link here from site356
  (2026-10-29) until then, is in the footer, Menu and the account's menu
  (the Library left the bar when it became the gallery's Sets tab,
  browse, 2026-11-02), then
  **Open the studio** · Account (Sign in, a `.cta.ghost`, until you are,
  then your avatar: the account menu, below), the account last at the
  far right (the owner, 2026-10-23: "an obvious pattern"; design_flow.mjs
  fails a header in another order), from 900 px. Four links at most, as
  the owner capped them (2026-10-20), and two buttons; Download moved to the
  footer and Menu (`tests/test_site_shell.py`). Under 900 px the mark, the way in and Menu
  (your avatar, once signed in), the last 16 px from the edge as the
  page's words are, down to 320 px: where the bar has no room for the
  word, the mark is the cube alone, the word wrapped out of sight with
  no breakpoint of its own (design_flow.mjs fails a header that runs
  into the gutter at 320, 360 or 390 px). Open the studio is one line in
  every language and never shrinks (the lead, 2026-12-06: two lines
  beside Menu read as a cramped bar): where the bar is short of room the
  word Brickworks gives way first and the cube stays, its name still
  Brickworks to a screen reader (site_lang_flow.mjs checks the word is
  whole or wholly out of sight on every page it opens, never cut). Never
  a shorter word for a language than its own. Everything in it is 44 px
  tall, a finger's: the mark, its links, Open the studio and Sign in (the
  regular `.cta`, 44 px at 16, not a size of their own), Menu and your
  avatar's button (2026-10-26; they were 36-42). The footer (sitefoot,
  2026-12-10, the owner: "make that section look better ... a copyright
  for brickworks or something very subtle down there"), three bands: the
  mark and a line of what Brickworks is, beside five columns of links
  (Product, Tools, Community, Help, Legal, each named by a `.foot-h`, the mark's
  word on their line; five across from 1280 px, three under that, a phone's
  two; Tools, the pages for a photo or a file in hand, since toolsB
  2026-12-18), five to a column at most, each link 32 px tall
  under a mouse and a finger's 44 on a phone (at 1440 px it is 440 px
  tall: a profile at 1280 stays under account_page_flow's 2,000 px); then,
  under a hairline, the bar (`.foot-bar`): "© 2026 Brickworks" at its
  start, its years written by `tools/site_shell.py` from the build's date
  and never typed (a range from 2027), and at its end the theme and the
  language (a globe in the dropdown, the words for screen readers), on a
  phone across the width as on Menu; then one short paragraph in the
  smallest words (2026-10-29, the owner on three paragraphs of small
  print: "a dumpster fire"): the LEGO Group's disclaimer and other marks
  word for word (tests/test_trademarks.py) and the LDraw library in a few
  words. Every other mark's owner (the AI apps' makers among them) is
  named at /terms#notices, Legal's Notices, and never in the footer (the
  owner, 2026-12-10). The row of eleven links it was read as one line nobody scanned.
- **One type scale** (`--t-display` 42-76 px, `--t-h1` 32-48 px,
  `--t-section` 28-40 px, `--t-h2` 22-26 px, `--t-h3` 18 px, `--t-lede`,
  then the words: `--t-body` 16,
  `--t-small` 14.5, `--t-tiny` 13, `--t-micro` 12): `h1` is a page's
  title at `--t-h1` on every page; the home page's one line too, so its
  shelf stays in the first screen (landfix; it was `h1.display` before the
  shelf); `h2` a section's, at `--t-h2` wherever it is (a model's
  About it and More by, a settings row, a notice, a dialog's title, a
  legal page's parts); `h3` a part of a section, at `--t-h3`. A page
  does not size its own titles, and design_flow.mjs fails an h2 or an
  h3 drawn at any other size. There were three sizes of h2 and four of
  h3 (2026-10-26), and `--t-h2` was 23-30 px: one size for every section
  head made it 22-26, so a settings row or a dialog is not shouting. The
  one exception is a landing page's section title, `h2.title` at
  `--t-section` (home, plans, download; site356), which design_flow.mjs
  holds to that step instead.
- **One rhythm** (`--s-1` 4 px to `--s-8` 64 px, `--page-top` above a
  page's title, `--section` between sections).
- **One mark, one file** (brand373, 2026-10-29): `web/icon.svg`, the cube
  with a corner cut away (docs/TRADEMARKS.md). The header's and footer's
  `.chip` (26 and 22 px) show it as it is, in both themes: its three faces
  read on the light page and the dark alike. `tools/web/make_icons.mjs`
  draws every other picture of it from that file: the favicons
  (`favicon-32` the mark alone, the rest on the dark tile `#14181e`), the
  app's icon (`assets/icon.png`, which About shows), the desktop's boot
  splash (`assets/splash.png`, on the app's face), and a byte-for-byte copy
  for the app, `assets/ui/mark.svg` (the app reads nothing under web/).
  Change the mark in `web/icon.svg`, run the script, commit what it wrote;
  `tests/test_mark.py` and `tests/test_boot_splash.py` fail on a copy that
  drifted. In the app it heads **the app's header**
  (appchrome, 2026-11-23, `src/ui/app_header.gd`), the site's own: the mark
  at 26 px and the name at 18 px bold at the left, the app's menu and
  Account at the right, 60 px and a line on the site's `--bg`, in every mode
  of the app (the studio, a shared model's viewer, Build it's step player,
  the page laid out by hand); what a mode adds goes under it, never in its
  place. The owner found Build it's view with no mark in its header ("it
  seems obvious that you should build a cohesive consistent view in that
  regard when using the app"). In a browser the mark is the way home, as
  the site's is, and the app's menu is **Menu** beside Account (About, the
  website, the docs, your account, Back to brickworks.diy); the desktop app
  keeps that menu on the mark, where a CAD program keeps its logo's menu. A
  phone's top bar is the same header with its tools in it, Menu at the
  right holding Account, as the site's phone header does. What came into
  the feed is a count over Account's corner, as the site draws it, never in
  its words: written in, it widened Account as it came and moved Menu from
  under the pointer. Where a window is too narrow for the studio's menus
  and the header at full size on one line, the header takes fewer points,
  the same in every mode.
  `tests/test_app_header.py` fails when its numbers and site.css's part, and
  `src/dev/appchrome_probe.gd` compares the header across the modes. It is
  never drawn on the model, a render or an export.
- **Four breakpoints** (2026-10-26): **600, 900, 1200 and 1600 px**, and
  no others, in `site.css`, `directory.css` and a page's own `<style>`.
  Under 600 is a phone, 600 to 900 a tablet, 900 to 1200 a laptop, 1200
  to 1600 a desktop, 1600 and over a wide one. Written in the range form,
  `@media (width < 600px)` and `@media (width >= 600px)`, so a query and
  its opposite name the same number. There were 13 (389, 480, 520, 599,
  620, 640, 700, 860, 1100 and the four), each a unit's guess at its own
  page; a layout that needs another width is made fluid instead.

## Themes

Dark, and light (2026-10-22, the owner: "a light color theme as an option
so user can choose between dark/light"). The person chooses System, Light
or Dark in the footer of every page, on Menu at a phone's width and in
Settings; System, the default, follows the computer. `web/theme.js`, in
every page's `<head>` before the stylesheet, sets `<html data-theme>` from
the choice kept in the browser before anything is drawn, and the two
`theme-color` lines so the browser's bar is the page's colour. The light
set in `site.css` is written twice, under `:root[data-theme="light"]` and,
with no choice, `prefers-color-scheme: light`; `tests/test_site_contrast.py`
fails if they differ, and measures every text token on every surface
(4.5:1) and the state edges and a field's edge (3:1) in both. Never a colour outside the
tokens: a page that needs one adds a token.

## Languages

The landing page and the download page in German, French and Spanish
(2026-11-01), the app's four with English, and since 2026-11-02 the
plans, the FAQ, the comparison, the gallery and the LDraw library
(`tools/site_lang.py` PAGES). Each is the English page
with its words in the language, at /de, /de/download and so on, written
by `tools/site_lang.py` from `web/_lang/<code>.json`; the layout is the
English page's, so a translation that runs longer than its English must
still fit a 390 px phone (`tools/web/site_lang_flow.mjs`). A visitor gets
the language they chose, else their browser's first the site has, else
English: `web/theme.js`, which also sends every link into the app with
`?lang=<code>`. They choose it beside the theme in the footer's bar, a dropdown
(`select[data-lang-choice]`) of the four, each named in itself. Scripts
say their words through `say()` (`web/card.js`, `window.brickworksLang`
on a classic script), numbers through `number()`, and an address of their
own page through `location.pathname`, never "/gallery", so a German
gallery stays at /de/gallery. Every `say("...")` they make needs its
entry in each language, or `tools/site_lang.py --check` fails. The
sign-in's dialogs (`web/account.js`) open on every page, a copy or not, in
the language chosen: their words come from `/<code>/words.json` where the
page has none, and a word in them not said through `say()` fails the same
check; so does First steps after them (`web/first-steps.js`). A set's
page is written on the server (`api/_sets.js`), in the language at
/de/library/set/<number> and so on, by the same `say()` and the gallery
copy's chrome; its set's name is as LEGO® publishes it, never translated,
and each language's page names the others (hreflang) with itself as its
canonical. So is a shared model's page (`api/share.js` `sharePage`), at
/de/m/<id> and so on: its chrome, counts, dates, version lines and parts in
the language, and what its builder wrote as they wrote it; a card on a
copy opens the model's copy. Where it leads is in the language too: its
designer's profile (/de/u/<handle>), a set of the LDraw library
(/de/library/<id>), its embed and the 3D view; a link to a profile is
written `${langAt()}/u/`, never "/u/". What the server tells a visitor is
said in the page: an error or a why_not through `told()`, each sentence
an entry, and rules and checks from their data (`rulesSaid`,
`brokenSaid`), not from a sentence the server wrote. A theme of the sets is said by `themeSaid()` (`web/card.js`), by
the app's own entry for it (`locale/<code>.po`, context "theme"), so the
Library and the site name it alike. "LEGO®" stays an
adjective in every language; the company is die LEGO Gruppe, le Groupe
LEGO, el Grupo LEGO (`tests/test_trademarks.py`).

## Tokens

The colours (`--bg`, `--bg-soft`, `--panel`, `--panel-hi`, `--line`,
`--line-strong`, `--ink`, `--ink-soft`, `--ink-faint`, `--accent`,
`--on-accent`, `--focus`, `--bad`, `--green`), each with its light value:
a near-black ground (`#0b0c0e`) and a warm white one (`#fbfbfa`) since
site356, 2026-10-29. And:

| Token | Value | For |
|---|---|---|
| `--accent-edge` | the yellow; `#a67c00` in light | an edge that marks a state: a pressed toggle, the New pill, the older-version box, a checkbox. The yellow is 1.33:1 on the light pages; a yellow button keeps the yellow |
| `--accent-ink` | the yellow; `#7a5b00` in light | the accent as words: an eyebrow, a group's row in a table (4.5:1 on every surface, measured) |
| `--accent-soft`, `--accent-hi` | the yellow, see-through; the yellow lit | a badge's or an icon tile's ground, a field being typed in; the top of a primary button |
| `--line-strong` | white or ink, 16-20% | a control's edge at rest, a card under the pointer, a menu |
| `--shadow-1`, `--shadow-2`, `--shadow` | three steps | resting (a card, a ghost button), raised (a card under the pointer, a featured plan), floating (a dialog, a menu, the app's picture) |
| `--highlight`, `--shine-btn` | an inset line of light | the top edge of a raised surface; a primary button's |
| `--glow`, `--studs` | the yellow's light from above; a faint grid of studs | a landing page's opening (`.halo`) and its last offer (`.closing`) |
| `--brick-red`, `-yellow`, `-blue`, `-green` | the bricks' colours, both themes | the 404's wall |
| `--field` | `--bg-soft` | the fill of every field |
| `--field-edge` | `#6b717b`; `#80868f` in light | the edge of every field (and each box of an emailed code): 3:1 or more on every surface a field sits on and on its own fill, as WCAG 1.4.11 asks of what shows a control is there (sifix, 2026-11-15: `--line-strong` was 1.5:1). Under the pointer `--ink-faint`, typed in `--accent-edge` |
| `--control-h` | 44 px | a field's and a button's height, so side by side they line up |
| `--r-1`, `--r-2`, `--r-3`, `--r-4`, `--r-pill` | 6, 10, 14, 20, 999 px | corners: small (a chip, a code box), a control's, a card's or panel's, a large surface's (a plan, a dialog, the last offer), a pill's; a circle is 50% |
| `--control-radius`, `--radius` | `--r-2`, `--r-3` | a control's corners, a card's |
| `--t-code` | 0.92em | code in a line of words: a monospace face looks larger at one size |
| `--shade`, `--shine` | dark and light, see-through | a brick's lower edge and top: the 404's wall, a colour's dot |
| `--sheen-metal`, `--glint-clear` | light at the top left falling to shadow; a glint, both themes | a colour's swatch in metallic or pearl plastic, and in see-through (the minifig maker); its edge, as every swatch's, is `--line-strong` |
| `--scrim` | black, 55% | the dim behind an open dialog |
| `--avatar-1` … `-8`, `--on-avatar` | eight tiles, white | an avatar made from a handle, its letter 5.37:1 or more on each |
| `--motion`, `--motion-open`, `--ease` | 150 ms, 180 ms, an ease-out | a control answering the pointer; a dialog or menu opening ("Motion") |
| `--head-h` | 61 px | the header's height, which `main` fills the window under ("Steady loads") |

**Only the scale (2026-10-22).** Every font size is a `--t-*`, every corner
an `--r-*` (`--radius`, `--control-radius`), `0` or `50%`, and every colour
a token, in `site.css`, `directory.css`, a page's own `<style>` and a
`style=""`. There were 33 sizes and 16 corners for 7 and 2 tokens.
`design_flow.mjs` names any rule off the scale; a page that needs a colour
adds a token to `:root`, and only `:root` makes one. And **a count is
said once there is one**: never "0 likes" or "following 0" (a card, a
model's page, a profile, your account); a count that a press can make one
is on the page, `hidden`, for the script to show. One exception: the
gallery card's row of Like, Comments and Remix shows a quiet `0`
(`.n.zero`, `iconButtonHtml({ zero: true })`), since three bare icons in a
row read as counts missing (the lead, 2026-11-23); the label still says no
0.

## Components

- **Field**: every `input` (text, email, search, number, url, file),
  `select` and `textarea`, styled by element at zero specificity
  (`:where`), so none is left to the browser and a page can still size one.
  16 px type, `--control-h`, `--control-radius`, a 1 px `--field-edge`
  border (3:1), the `--field` fill. A **dropdown** is the same box with its own arrow in
  the page's ink; a required one's hidden first choice ("Month") shows in
  `--ink-soft` until one is made. A **file picker** is the box, its button
  drawn as a secondary one.
- **Field label**: in a `form`, a `label` holds its words above its field;
  `small` inside it for the quieter part.
- **Date**: dropdowns, never the browser's date box (which draws itself,
  and differently in every browser). A date of birth is month and year
  (the age question's `dialog .when`); a day is `fieldset.date`, its words
  the legend, then day, month and year side by side in `.dropdowns`
  (/admin's challenge days).
- **Checkbox and radio**: the browser's own, 18 px, in `--accent`. With its
  words: `label.choice` (or `.tick`).
- **Switch** (uxfixJ): a setting that is on or off is
  `input[type=checkbox].switch` in its `label.choice`, its words first and
  the switch at the row's end, 40 by 24, `--accent-edge` when on, as the
  studio's Settings draw theirs (SettingSwitch). A box stays a box where it
  is one of several to tick (a list's choices, the grid of what you hear
  of, and where).
- **One name, one yellow a screen** (onecta, 2026-12-06): the way into the
  studio is called **Open the studio** everywhere ("Open in the studio" for
  a model; "Studio öffnen", "Ouvrir le studio", "Abrir el estudio"),
  never "Open the app", "Start building" or "Open Brickworks"
  (`tests/test_one_door.py`). A screen shows at most one yellow button:
  the header's Open the studio is it on a page with no primary of its
  own, and steps back to a secondary button on a page whose content has
  one (a model's Build it, the home's Open the studio or, signed in,
  Share a build; site.css "One yellow a screen", by `:has()`). A card's or
  a post's verbs are never yellow, nor a picture's View in 3D, nor the
  beta bar. `design_flow.mjs` counts the yellows on each screen of every
  page and `primary_flow.mjs` on the six most visited
  (`tools/web/yellows.mjs`).
- **Buttons**: primary `.cta` (yellow, the way in, lit from above with
  `--shine-btn`), secondary `.cta.ghost` (on the panel's ground with an
  edge of light; any `button` with no class is the same without the
  ground), quiet `button.link` (underlined words;
  `a.link` for one that goes somewhere).
  `.small` (36 px) for a row of actions on a card or a list, `.big` for a
  page's opening offer; a button beside a field is the regular size. A
  toggle that is on (`aria-pressed="true"`) has the accent edge. A
  `<summary>` that opens something is `summary.cta.ghost`.
- **Sign in with orangecheck**: our own `.cta.ghost` with `data-oc-sign-in`
  and a `<span data-oc-mark>` holding its mark's place, made orangecheck's
  by its own code (`web/oc-button.mjs`, `account.js` `orangecheckButton`):
  its mark in the button's ink before the words, its busy state, its window
  opened from the click. `web/oc-button.css` is orangecheck's too, at zero
  specificity, so every rule here wins; it holds the mark's size and the
  44 px target `--control-h` gives every button already.
- **The sign-in dialog** (`account.js` `askToSignIn`; signinux, 2026-11-14,
  laid out as Vercel, Linear and Notion set out a second way in): two equal
  ways in, one under the other, each a `.cta.wide` the form's width and
  44 px tall: the address and **Email me a code**; then `dialog .or` ("or"
  between two hairlines); then, in `dialog .elsewhere` one under the other
  and as wide, **Sign in with Google** and **Sign in with GitHub** (`a.cta.ghost.wide.way`,
  each with its own mark, `.way-mark` 18 px; signin3, 2026-11-24, only
  where the deployment offers them) and **Sign in with orangecheck** and its
  one plain line; under them one centred `small` line, `dialog .made-line`,
  that signing in also makes the orangecheck account, with **What is
  that?** (no box: the server makes it); **Not now** last, a quiet
  `button.link`. While orangecheck's window is open the two ways give
  place to `dialog .waiting`: a ring, "Finish signing in in the orangecheck
  window", **Show the orangecheck window** (the same window to the front)
  and **Cancel** (it closes, the dialog as it was). How the window ended,
  when it did not sign in, is said under its button in orangecheck's words
  (`.oc-said`): calm ink for a window closed, a callout with the accent
  edge for one the browser blocked, `--bad` for one that failed, the focus
  back on the button. One click on the header's **Sign in** (bar or phone
  Menu) opens this dialog over the page; signed in, the page stays and
  draws what a signed-in person sees (`brickworks:signed-in-done`).
- **The code from the email** (`web/code-boxes.js` `codeBoxes`, the app's
  `CodeBoxes`): one box per digit (the deployment says how many, api/otp.js
  `digits`), centred in a row the form's width, 56 px tall, an eight-digit
  code read as two fours; the row a labelled group ("The code sent to …"),
  each box "Digit 1 of 8", the number pad, the first box
  `autocomplete="one-time-code"`. Typing moves on, Backspace steps back,
  the arrows move. A paste or a fill anywhere is read by one rule, the
  site's and the studio's (`readCode`, `read_code`): a run of exactly as
  many digits as there are boxes, one space or dash allowed inside
  ("1234 5678"), the email's words around it or not, is laid from the first
  box and sent; anything else ("123456789", six digits of eight) is laid
  and waits. The last digit in sends it: the one that fills the row, or one
  typed into its last box; a digit changed mid-row waits. A form never
  sends a code short of digits ("Enter all 8 digits of the code."). A
  refused request for a code says when to ask again, by the person's clock
  ("Try again after 14:32", api/otp.js `retry_at`). Read-only while it is checked;
  refused, the row shakes once (still under reduced motion) and empties
  with the focus in the first box. Its words under the button, troubles in
  `--bad`. The same row on the connector's sign-in (`/oauth/authorize`) and
  Settings' two codes; deleting an account never goes by itself.
- **Dialog**: the `dialog` element (sign in and the age question in
  `web/account.js`, report it in `web/report.js`): a `--panel` card, its
  title an h2 that names it (`aria-labelledby`), the form, the buttons
  last with the primary first. Opened with `showModal()`; `web/kit.js`
  keeps the keyboard in it (Tab from the last control comes round to the
  first) and, closed, gives the focus back to what opened it, or to the
  More menu's button when what opened it was folded away with the menu.
- **Ask** (`web/kit.js` `ask` and `tell`, `dialog.ask`; dialogkit,
  2026-11-23): the question before an act and the word after one, on the
  site and in /admin (`admin-kit.js` passes it on), never the browser's
  `confirm()`, `alert()` or `prompt()`, which looked like another program's
  and asked in its words (the owner found them in /admin). `await ask({
  title, body, yes, no, danger })` answers true or false: the title the
  question ("Delete this account and everything in it, for good?"), the
  body a line of what it does, `yes` the act's own words ("Delete my
  account", never OK), `no` Cancel. The site's dialog, as above: an
  `alertdialog` named by its title and described by its line, over the
  scrim, rising in over `--motion-open`, the answer first. `danger` (it
  cannot be undone, or it takes something from somebody) makes the answer
  `.cta.ghost.danger` and puts the focus on Cancel, the safe choice; else
  the answer is the yellow `.cta` and has the focus. Escape and a press on
  the scrim answer no; Enter answers whatever button has the focus, so it
  confirms only from the answer. Closed, the focus goes back to the button
  that asked, once that button is let go (an act's button is held while it
  runs); an ask over /admin's sheet gives it back in the sheet. On a phone
  (under 600 px) it is a sheet from the window's foot, the buttons stacked
  its width, Cancel last, under the thumb. `tell({ title, body })` is the
  same with one OK, for what went wrong after an act (Talk's Remove). Words
  through `say()`, each with its de/fr/es entry. No `prompt()` was ever on
  the site, so there is no field for one: a question that needs words is a
  form on the page or in a dialog of its own. `tools/check.sh` (and its
  `--lists`) fails naming the file and line of any bare `confirm(`,
  `alert(` or `prompt(` in web/ or api/; `tools/web/ask_flow.mjs` drives
  the ask with the mouse, the keyboard alone and a screen reader's tree;
  other flows answer it with `tools/web/asks.mjs` `answerAsks` where they
  accepted a confirm.
- **Sheet**: `dialog.sheet`, a dialog at the window's right edge, the
  window's height, holding one row of a list whole over the list it came
  from (/admin's account and an act of its audit; Stripe's, Supabase
  Studio's side panel): its `.sheet-head` the h2 and Close (an
  `.icon-btn`), its `.sheet-body` scrolling inside it. The whole width of
  a phone. Opened with `showModal()`; Escape, Close or a press beside it
  closes it.
- **Card**: `.card`, a panel of words.
- **Badge**: `.badge`, a short label that says what kind (Recommended,
  Two months free): `.accent` on the accent's soft ground and edge,
  `.good` green. A pill is a fact or a filter; a badge is a label.
- **Callout**: `.callout`, a note (its edge `--focus`), `.tip` (green),
  `.warning` (red) or `.accent`; its `.callout-title` first. The docs'
  until site356, now any page's.
- **The landing kit** (home, `/plans`, `/download`; site356): `.section`
  (a landing page's section, its head a `.section-head`: an `h2.title`
  and a line, and a way to more at the right; not `content-visibility`,
  which drew a full-page screenshot blank under the first screen and hid
  a section's words from innerText, site356), `.halo` (the opening, lit
  by `--glow` over `--studs`), `.features` of `.feature` panels (a
  `.glyph`, the sprite's icon on the accent's soft tile, an `h3` and a
  line), `.steps` (an `ol`, each step numbered in the accent), `.split`
  (words beside a picture, `.flip` the other way round), `.ba` (two
  pictures of one thing, before and after, each named by a `.badge`),
  `.tier` (a plan's card: `.name`, who it is for, `.price` with its
  `small` line, the way in, `.ticks`; `.featured` edged and lit in the
  accent), `.ticks` (a list, each with a green tick), `.table.matrix`
  (what each plan has: `tr.group` rows, `.has` and `.hasnt` marks, each
  with its word for a screen reader) and `.closing` (the last offer).
  And `.tile` (landing, 2026-11-03; docs/HOME.md): a panel of a
  picture (`.pic`, across its top on a model's ground, its shape the
  page's) and its words under it (`.words`: an `h3` or a name, a line,
  then its way on, a `.more` link or a `.go-on` button at its foot); one
  link round it all (`a.open`) lifts it under a mouse as a card; `.flat`
  has a `.glyph` where the picture would be; `.challenge` is lit in the
  accent as the plan to choose is; `.pic.sets`, four sets' pictures, each a
  link, two by two, the library's glyph until they come. The home's
  models, benefits and community are tiles.
- **Table**: `.table`, a `<table>` of facts in a box, a Scroller (below)
  where the table is wider than the page: a named region the keyboard
  reaches and scrolls (`role="region"`, its `aria-label` or
  `aria-labelledby`, `tabindex="0"`; the docs name each by the heading
  over it, `tools/docs_site.py` `named_tables`). Each row's name is
  its `th scope="row"`; a number is `.n`, right-aligned in even figures.
  `.table.wide` is many columns, /compare's field: each at least 130 px,
  its headings in the ink, and each row's name kept in view on the page's
  ground while the rest scrolls past it on a phone. The FAQ's dimensions
  and /compare's field (2026-10-24, from the FAQ's own copy). /admin's
  are `.table` too (console1, 2026-11-12): a column that sorts has
  `th[data-sort]` (text, number or time), made a `button.link.sort` in its
  own words by `web/admin-kit.js`, `aria-sort` on the one sorted with an
  arrow that says which way; a row asked for by its address
  (`/admin#report-N`) is `tr.asked`, lit in the accent.
- **Command**: `code.cmd`, a line to type in a terminal, in a box of its
  own that wraps, so a long one (a checksum check) never runs past the
  edge of a phone. The download page puts a Copy (`.cta.ghost.small`)
  beside each; the FAQ's connector command has none.
- **Disclosure**: `details.qa`, a panel whose summary opens what only
  some people need: the FAQ's answers, the download page's first-launch
  steps and checksums.
- **Model card**: `.model`, the one card for a shared model on every page:
  the gallery, the landing page's strip, a profile, a collection, a model's
  remixes, your account. One renderer, `web/card.js` `cardHtml`, a pure
  string function: the server's pages draw with it (through
  `api/_card.js`, which `tools/deploy.sh` replaces with the file itself)
  and the browser with `modelCard`, the same string parsed, so the two are
  the same markup (`tools/web/card_check.mjs` proves it). Its picture is
  4:3, the middle of the 1200 x 630 one by `object-fit: cover`
  (docs/SOCIAL.md D3), with its marks over the top-left corner (`.marks`:
  the Tested `.pill.good`, and 3D on a set LDraw has modelled), one row of
  them: a mark that does not fit is left off whole. How a model was made
  is no mark of a card's (2026-11-02): its own page says it among its
  facts (`.pill.made`, With the assistant or Brickify). A mark carried by 90% or more of the cards on a page (four cards
  or more) tells none apart and is not shown: `<body data-quiet>` names it
  (`quietMarks`; the server's pages say it as they are made, and in a
  browser it is said again whenever cards `modelCard` made come onto the
  page, before it is drawn).
  They stacked two and three rows deep, 30% of a phone's picture, and
  every card said "Tested" and "Assistant" (site273). It is an
  `article`: its name (`a.open`, 16 px at every width) is the one link to
  the model, stretched over the whole card, so the designer's name and its
  controls sit inside it as links and buttons of their own (`position:
  relative; z-index: 1`). Under the name, one line, `.by`: the designer's
  `.small` avatar and name (`a.who`, to their page), its size, then
  `.acts`, its numbers, each an icon and a count and none at nought: likes
  (a `.tally`), builds finished and comments. Where somebody else modelled
  it (`modelled_by`: a set from LDraw's library the house shares), they
  lead the line instead, their initial for an avatar (`.who.modeller`,
  "Modelled by" them said on hover), and a `small.via` line under it says
  "Shared by" the sharer (sitebold, 2026-11-23: forty of the gallery's
  cards read "Brickworks"). Then a line each for what it has (Moves, what
  your collection holds, what it won). Where the page passes `like: true`
  (the gallery), the card ends in `.social`, what people do with a model,
  as a post on a social site does (sitebold): Like (`.icon-btn.small`,
  `aria-pressed`, named with the model), Comments (to its page's
  comments) and Remix (`/app?copy=`, into the studio), each its icon and
  its count once there is one (no 0: sixteen cards of "♡0 💬0 ⑂0" read as
  a dead site, feedcards), then its builds, at the card's foot so a row's
  icons are on one line; the picture carries only
  its marks and Save. It replaced a like over the picture's corner and a
  row that held only an empty heart, a fifth of the card. In
  `.models` (a grid: two to a row on a phone, three from 600 px and four
  from 900 px up, the owner's four a row on a desktop, 2026-10-29, so a
  page of 24 is whole rows at every width; the gallery's own feed, each
  picture its card's hero, one to a row on a phone, two from 600 px, three
  from 900 and four from 1200, the owner's four on a desktop (2026-10-29); on a phone the week's pick comes before the
  month's challenge, so the first picture is 314 px down, sitebold), `.models.compact` (more to a
  row, beside a rail) or `.models.scroller` (one row of them, a
  Scroller). A card that carries an action keeps it inside, at its foot
  over the card's link as the designer's name is (a collection's Follow, a
  challenge's Vote), never in a row of its own under the card: so
  `.models.wide`, one to a row on a phone for a button under each card,
  went with the challenge's old entries (challengepage, 2026-11-13).
  A set of the LDraw library (`/library`, library333) is the same card:
  its name the link to `/library/<id>`, its cover (the app's own
  renderer's, the model on nothing), "Modelled by" whoever modelled it for
  LDraw, and a `small.set` line, its number · theme · year.
- **A list's pages** (`web/pager.js`, `.pager`; site357, the owner's "a
  consistent best practice pagination system", 2026-10-29): every list
  pages the same way, the gallery, the LDraw library, a person's models
  and likes, a collection, the collections directory and a challenge's
  entries. Pages of 24 (`PAGE_SIZE`). Under the list: the count
  (`.pager-count`, "Showing 25–72 of 1,234 models", or "Showing models
  1–48" where the list cannot say how many), Show more (`a.cta.ghost.pager-more`,
  the way on: the next page put after these when pressed, never by itself
  as the end nears; asked for ahead once it nears the screen, so a press
  is answered at once, and a press while it is still coming is kept), and
  the numbered links (`ol.pager-pages`: Previous, the first, a window round
  the last page shown, the last, Next, each a real link to `?page=N`; the
  pages shown on the accent's soft ground, the last of them `aria-current`
  and edged; under 600 px only the numbers beside it, the first and the
  last, and Previous and Next as their arrows). Over the list, on a page
  opened at `?page=N`: Show earlier (`.pager-earlier`), which puts the page
  before it back above it. The address says the last page shown, put back
  as each comes; after a press the keyboard is on the first new card and a
  screen reader hears "24 more models" (`[data-pager-said]`); Back puts the
  same pages back and the card left where it was; a page that does not
  come says so where the count is and Show more says Retry. One list, one
  pager, all in one markup that `pagerHtml` makes for the server's pages
  and the browser's alike, with `<link rel="prev">` and `rel="next"` in a
  server page's head (`pagerLinks`). A server page needs only
  `<script src="/pager.js" type="module">`: its `nav` with
  `data-source="page"` is paged by reading the next page's own HTML. A
  page that draws its own list calls `pager({ list, load, href, drawn })`,
  `load(n)` answering `{ items, more, pages, total }`, and `start()`; a
  card put in later fires `pager:drawn` on the list (`web/follow.js` wires
  a collection's Follow on it). Not for shelves (`.models.scroller`).
- **Width**: one for every page, `.wrap`: the window less its
  `--gutter` (16 px on a phone, 24 from 600 px, 32 from 1200 px;
  gutters (`--gutter`: 16 px on a phone, 24 from 600 px, 32 from 1200 px;
  sitepolish), up to `--page-wide` (1,600 px), the header's and the footer's
  too, so every page's edges are the gallery's and the header's (homefix,
  2026-11-23, the owner: Talk "does not have the same page width as the
  other pages"; a page of words had kept a narrower `--page`, 1,140 px,
  its edges 54 px inside the header's at 1280). A page of words keeps its
  lines to a measure inside it (`.prose` 760 px, `.lede` 60ch, a
  setting's 70ch); a page whose content is centred (plans, beta) centres
  it inside the width (`.narrow > *` at 980 px). `.wrap.wide` is the same
  width (the class stays as a name). design_flow fails a page whose first
  `main .wrap` is not at the header's edges; tests/test_page_width.py
  fails any page width set but `.wrap`'s, and Talk's pages off `.wrap`. A
  model's page: from 1200 px its column is 480 px, room for its action
  bar in one row inside the panel it is from 900 px (site357), and its
  picture the rest; on a phone (under 600 px) its picture is square, and
  from 900 px 4:3 (16:10 from 1600 px, so it stays on a 900 px tall
  window's first screen), as tall as the column beside it, where it was
  the picture's own 1200 x 630 and 380 px tall beside a column of 560
  (sitepolish); in each the model is drawn as large as its width lets it
  (`web/model-page.js` `fitPicture`, by transform alone, so nothing
  shifts); between 600 and 900 px the frame is the picture's own shape.
  Its facts are one quiet line of words, a dot between two on a line,
  those that lead somewhere links, not pills. Where it came from (a
  remix's source, what it changed, what it is based on) is a panel under
  the picture, `.lineage`, and on a phone after the column, so the
  column holds the name, who made it, the actions and the counts; a model
  somebody else modelled heads the column with them (`.shared-by.credit`,
  "Shared by" its sharer under), as a set's page does (sitebold,
  2026-11-23).
- **One page pattern** (listkit, 2026-11-23; the owner: "the 'your feed'
  page vs the 'your notification' page are inconsistent widths and
  layouts ... building broken inconsistent slop"). Every page but a
  landing page (home, plans, download, beta) and an object's (a model, a
  person, a set, a challenge, a thread) opens on the same head, and every
  list page lays out the same way. Before, each was built on its own: h1
  tops at 93, 125, 172, 181 and 283 px at 1280, three heads (the
  gallery's band, Talk's crumbs, the eyebrowed hero), actions beside the
  title, under the lede or in a rail, three rows, three empty states,
  three pagers and asides of 300 and 320 px from 960 or 1200 px.
  - **The head**: `.page-hero > .wrap`, then `.page-head`: `.page-title`
    (the `h1` and one `.lede`) at the left, `.page-acts` (a button, a
    search, a date) at the right, their feet on one line; then the page's
    views as `.tabs` (or a `.tab-bar`: the tabs and a control at their
    end, the gallery's Top over) on the band's foot. No eyebrow. The `h1`
    32 px under the band's top, 16 on a phone, where the lede is left out,
    a search takes the next row, and the title's row is a control's
    height whatever is beside it. A server page draws it with
    `pageHeadHtml` (web/card.js), Talk's lists and its new thread; Talk's
    boards are sitebold's tiles, too large for the head's line of tabs,
    so they open its body over the threads.
  - **The list**: `.page-body > .list-layout`, the whole page's width:
    `.list-main` from the page's left edge, and from 900 px its
    `.list-aside` (320 px, 32 px from it, sticky, each `section` in it a
    panel) ending at the page's right edge. Every list page has the aside,
    and its column is kept while it has nothing to show, so the list is
    one width on every list page and in every state: two tabs of one area
    (the feed and the notifications) never differ, the owner's example.
    Pages that share a tab bar (the head's tabs, or Talk's boards) have
    their main column at one x and one width, which layout_audit holds.
    No column of its own width with empty sides (the lead, 2026-11-23); a
    row's words keep a 75ch measure inside it. Under 900 px, the site's
    breakpoint, the aside follows the list.
  - **A row**: `ol.list-rows > li.list-row`: `.row-pic` (a 4:3 picture, 96
    px, 72 on a phone) or `.row-face` (an avatar), `.row-body`
    (`.row-title`, `.row-said`, `.row-meta`: who and when), at most one
    `.row-act`, and a post's `.row-card` under the words; `.unread`,
    `.new` or `.pinned` edged in `--accent-edge`. The feed's posts, the
    notifications and Talk's threads (and the home's Talk strip).
  - **Empty** is `.state`, **more** is `.pager` with `.pager-more`, below.
  - **Words** (the FAQ, the legal pages, /takedown, /changelog, /compare,
    /share-model): the same head, then `.page-body` and `.page-grid`
    (`.page-toc` 220 px down the left from 900 px, `.prose` beside it);
    Your lists' rail is the same 220 px column.
  `tools/web/layout_audit.mjs` (run by design_flow, the release's
  `[design]`) holds every page to it at 1280 and 390, signed out and in:
  the container at the header's edges, the h1's left, top and size, the
  tabs' left and their distance under the head, the list's left and
  right edges and the aside at the right edge, each within a pixel of the
  feed's, whose own h1 is held to the tokens. It fails a page drawn its
  own way, naming it.
- **Page**: `main.page`: the space above the title, then its sections.
  `.prose` for a page of words, narrower and quieter.
- **An inner page** (site359, 2026-10-29): `.page-hero`, the whole width,
  lit by `--glow` over `--studs` that fade out under the words (the
  landing pages' `.halo`, quieter); then `.page-body`, and for a page of
  parts `.page-grid`: `.page-toc` ("On this page", or Settings' list) down
  the left from 900 px, sticky under the header, its part marked in
  `--accent-edge`; under 900 px a row of pills, its `ul.scroller`.
- **Empty**: `.state.empty` (`web/card.js` `emptyHtml`, or the same markup
  in a page), the one empty state for a list with nothing in it (uxfixJ;
  uxaudit5 found a dashed box, a bare field and a plain sentence on one
  page): its picture (`.state-pic`, the list's icon in a quiet 48 px
  circle), one line, and at most one way on (`.cta.ghost`, or the page's
  one primary), centred on a panel with the line every panel has.
  `.state` alone is the same panel for a failure or a note in the
  content's place (its words, then at most a line of links or one
  `.actions`). One laid out as a row (`.feed-ask`, `.share-drop`) keeps
  its start.
- **Gate**: `.gate`, what a page that is yours alone says signed out
  (Settings, Notifications, the feed, Your lists: one for all of them,
  listkit): its lede and Sign in, on a panel where the page's own would be.
- **Segmented**: `.segmented`, a few buttons in a row, the chosen one
  `aria-pressed="true"` and edged in `--accent-edge`, as tall as a field
  (its buttons 36 px); under 600 px and on a touch screen its buttons are
  a finger's 44.
  The theme (`[data-theme-choice]`: System, Light, Dark), with its word in
  `.theme-choice`; any `[data-theme-choice]` button works with no script of
  the page's own.
- **Pill**: `.pill`, a fact, a tag or a mark, small and round. A link or a
  button pill (`a.pill`, `button.pill`, `summary.pill`) is 32 px tall,
  as chips are on the phone apps people know, and takes the pointer's
  edge; on a touch screen a finger's 44 x 44 is drawn round its middle
  (Targets). A row that wraps leaves 12 px between its lines there, so
  each line's room meets the next's. `.good` green (Tested),
  `.new` edged in `--accent-edge`, `.tag` says "#" first, `small` inside
  for a quieter part (a handle). A row of them is `ul.pills` or
  `div.pills`; `.pills.scroller` keeps them on one line, a Scroller (the
  gallery's kinds, the library's themes), and a chosen button pill is
  `aria-pressed="true"`, edged in `--accent-edge`. A choice of one as pills
  is `label.pill`s each holding a real radio (`.visually-hidden`), the
  checked one edged the same and the focus ring round the pill (Start a
  thread's board, uxfixM). The one pill: a model's facts and tags, its Tested mark,
  the gallery's tag filter, a comment's Designer and its step, the feed's New,
  whom you follow on your account. There were seven copies.
- **Tabs**: `.tabs`, a row of links or buttons, the one shown
  `aria-current="page"` (or `aria-selected` in a tablist), underlined in
  `--accent-edge`, a count in `.n`; a Scroller by its own class, which
  on a phone scrolls inside itself. For the gallery's Top · New ·
  Following · Builds · Collections · Sets, each switched in place (a page
  to browse, below), and a profile's Models · Builds · Lists
  (docs/SOCIAL.md U3, U5).
- **Scroller** (scroll367, 2026-10-30, the owner: "the inline horizontal
  scroll elements… follow our style pattern for how that should best
  practice work"): **the one way anything on the site scrolls sideways.**
  There were seven, each a unit's own: rows of cards, of pills, of
  pictures and of builds, the tabs, the tables and the docs' code, one
  fading at its edge, most with no scrollbar and no other sign of more,
  none with a way through for a mouse. `site.css` "the scroller" and
  `web/scroller.js` (loaded by `web/kit.js`, so every page with the kit
  has it; /admin imports it). A row of items is its component's class and
  `.scroller`: `.models.scroller` (cards), `.pills.scroller`,
  `.media-strip.scroller` (a model's pictures), `.build-strip.scroller`
  (photos of real builds), a `ul.scroller` of links (an inner page's
  contents on a phone). `.tabs` is one by its own class. A **box** wider
  than its room scrolls the same way, but freely, with no snapping,
  gutter or buttons: a `.table`, the docs' `.code`, /admin's
  `.card.scroller`. Every one:
  - **scrolls inside itself, never the page**, and a swipe past its end
    never takes the browser back a page (`overscroll-behavior-x:
    contain`); a finger's swipe carries on as the phone's own does;
  - **says there is more**: its edge fades (a mask) on a side with more
    and only there (`scroller.js` keeps `data-more`, "start", "end" or
    both, as it scrolls, changes size and fills); its start fades as far
    as an item comes to rest (16 px), its end wider (40 px), since a row
    of pills or tabs can be cut between two. A row of cards sizes its
    cards to the row, as many as a grid has at that width less a half
    (1.5 on a phone, 2.5 from 600 px, 4.5 from 900, beside the grid's
    four; a card 180-300 px), so the next one always shows in part;
  - **comes to rest on an item**: each item's start snaps to the row's
    (`scroll-snap-type: x mandatory`), clear of the fade
    (`scroll-padding-inline`). A `.scroller` row reaches into the page's
    16 px gutter (`margin-inline: -16px`, as much padding), so its first
    item starts at the page's edge, under the words over it, and on a
    phone the row runs to the screen's edge. `.scroller.inset` is a row
    that does not start at the page's edge (the gallery's kinds, after
    Filters; builds inside a designer's row) and keeps to its box;
  - **has Previous and Next for a mouse** (`@media (hover: hover) and
    (pointer: fine)`): `.icon-btn.small.scroller-go` buttons, made by
    `scroller.js` after the row and tied to its two ends by anchor
    positioning, on the panel's ground over its fade, each hidden at its
    own end (the focus, if it was on one, goes to the other). A press
    scrolls a page of items: on, the first not wholly in view comes to
    rest first; back, the first in view goes to the far end. With them
    the row's scroll-padding and fades are 44 px, so what comes to rest
    is never under one. Their names say which row ("Next: Made in
    Brickworks"). A finger swipes, and has none; a browser that cannot
    tie them to the row has none either, and scrolls as a finger does;
  - **is named and reached by the keyboard**: a row of links or buttons
    is a `nav`, or `role="group"` with `aria-label` or `aria-labelledby`
    (not `region`, which the section it is in already is); a box is
    `role="region"` with its name. A row's items take the focus, and
    the browser scrolls one focused whole into view, its ring drawn
    inside it so the row does not cut it off; a box with nothing to
    focus takes the focus itself (`tabindex="0"`; a table carries it,
    and `scroller.js` gives it to any other, a block of code, while it
    overflows);
  - **shows its scrollbar**, thin, while the pointer or the focus is in
    it (`scrollbar-color` only, its room kept, so nothing moves);
  - **is smooth**, a press of Previous or Next or a tab marked on a
    model's page gliding there, but for reduced motion;
  - **holds still**: the buttons are positioned, the fades a mask, and a
    card's picture its 4:3 before it comes, so nothing moves as it loads;
  - **ends in See all** where it is the start of a longer list: in its
    head, `.scroller-head` (its `h2` and the link at the far end: the
    gallery's shelves, the feed's latest), or a landing section's
    `.section-head`; a row that is the whole of something (pinned
    models, a model's pictures) has none.

  `design_flow.mjs` judges every scroller on every page, at its start
  and its end, at 390 and 1280 px in both themes: named, contained, its
  scrollbar thin, a row snapping, a fade on each side with more and on
  no other, the keyboard able to reach one with nothing to focus, and a
  row's Previous and Next shown only to a mouse, hidden at their own
  ends and never over what is in view. `web/_kit.html` shows a row of
  cards and a row of pills.
- **Avatar**: `.avatar`, a person's picture or one made from their handle
  (`web/kit.js` `avatarHtml`: a round tile in one of eight colours, the
  same for a handle on every page, and the first letter of their name;
  never a figure's likeness, docs/TRADEMARKS.md). Sizes `.small` 24
  (a byline), 40, `.big` 64 (your account), `.huge` 112 (a profile; 64 under 700 px). It is
  decoration beside the name, so `aria-hidden`. A person's own picture
  (`.avatar.pictured`, supabase/avatars.sql) fills the same circle over its
  tile, and only this site's address for one is drawn. Somebody not known
  yet (your own in the header before the server has said who you are) is
  `.avatar.unknown`: the same circle blank on `--panel-hi`, never a letter
  or colour that may not be theirs. **Cropper**:
  `.cropper` in `dialog.crop-dialog` (`web/picture.js`), the picture chosen
  on a square canvas with the circle it is cut to, dragged and zoomed, the
  zoom two `.icon-btn`s (zoom-out, zoom-in) under it.
- **Icon**: `.icon`, one of the sprite's (`web/icons.svg`: like, save,
  share, comment, more, build, search, filter, award, zoom-in, zoom-out,
  reset, expand, shrink, close; and for the landing pages' features, stand, gear, move, file, book,
  people, devices, camera, spark, eye, monitor, globe, library, download
  and check; and back and next, a Scroller's Previous and Next;
  `web/kit.js` `iconHtml`),
  drawn in the words' colour. **Icon button**: `.icon-btn` (`iconButtonHtml`), round,
  as tall as a field (`.small` 36 for a card's row), its count beside its
  icon once there is one, never a 0. `.labelled` (`iconButtonHtml({ labelled: true })`)
  says a word for it too, between the icon and the count (`word`, its
  name unless said, and in its label): a model's Like and I built it
  ("Built"), which nobody reads from a glyph alone; on a phone (600 px and
  under) the row of six has room for icons and counts only, and the word
  is hidden there. Its label says its name and count to a screen
  reader ("Like, 12 likes"; "Like" at none); a toggle is `aria-pressed`,
  and pressed is edged in `--accent-edge` with its icon filled. A button
  that opens something rather than toggling (Save, which opens your
  lists) is `aria-expanded`, and `data-on` while what it stands for is on
  (the model is in one of your lists), drawn as pressed. The server's
  pages draw the kit from the same file: `web/card.js` makes the avatar,
  the icons and the icon button (`web/kit.js` passes them on to the
  browser's pages), and the server imports them through `api/_card.js`,
  which `tools/deploy.sh` replaces with `web/card.js` itself.
- **3D view**: `.view3d` (viewer369; `web/start3d.js` the way in,
  `tools/viewer/inline.js`, built into `web/viewer3d.js`; its looks in
  `web/view3d.css`, under `.model-page` or `.embed`), the model in 3D
  in its picture's place on a model's page, a set's and the embed: the picture's own
  box laid over it, so nothing on the page moves, on the picture's ground
  (`--picture-ground`, or `--render-top` to `--render-foot` for a picture
  drawn on a ground of its own), in either theme, and from where the
  picture was taken (a gallery model's from where the app opens a model, a
  library set's from ModelShot's corner). The picture says View in
  3D (`.go`) and is a button for it; its link stays the app's, for a
  middle click and a page without scripts. Nothing of it is fetched until
  it is asked for: then `/viewer3d.js` (three.js and all, about 150 KB
  over the wire) and the model's `scene.json`, its parts' geometry from
  the part store as the MCP card's (`tools/viewer/view.js`, one scene for
  both). While its parts come, the picture shows through with how far it
  has got along its foot (`.view3d-bar`) and in words (`.view3d-said`,
  `role="status"`); a failure says why there, with Try again, and leaves
  the picture. Its tools are `.icon-btn.small`s on `--panel` at its foot
  on the right (`.view3d-tools`, a `role="toolbar"`: Zoom out, Zoom in,
  Reset the view, Full screen as a toggle, Back to the picture) and
  Open in the app a link pill on the left (`.view3d-app`; under 520 px of
  view, at its head). How to turn it (`.view3d-hint`) shows for its first
  seconds in that pill's row, beside it, where that row has room the model
  does not need (within 3% of its size); in a short frame it is not shown,
  and its words are in the view's own name. The model is framed in the room
  these leave (`inline.js over`, `view.js fitting`, the studio's clear-rect
  rule): its box is under none of them as it opens, at any size, and the
  point it turns about is its own middle, so a finger turning it never
  moves it about the frame. **A card's view** (one of many on its page: a
  post in the home's feed, the gallery's pick, a quick build's entries;
  `open3d` `card: true`) is a video in a list: its tools, Open in the app
  and the hint come while it is touched, hovered or focused and fade 3 s
  after the last (`data-rest`, see-through and let through to the model,
  never hidden, so the keys and a screen reader reach each; a press that
  brings them back presses none of them). At rest the model has the whole
  card, framed in all of it and centred, as large as before any of this;
  nothing re-fits as they come and go. The feed's post and the gallery's
  pick name the app beside the picture too (Build it, Open in the studio).
  Full screen is no card: there they stay, and the model is framed clear
  of them. Turned by a
  drag, zoomed by the wheel once pressed (before that the wheel scrolls
  the page), the keys with it focused (arrows, + and −, 0, F). On a touch
  screen a finger up or down scrolls the page until the person takes hold
  (a drag across, two fingers, a tap: edged in `--accent-edge`). Still for
  `prefers-reduced-motion`. A model past what the device turns smoothly
  (3 million triangles under a coarse pointer, 9 otherwise) asks first:
  Turn it anyway, or Open in the app.
- **Action bar**: `.action-bar`, a model's page's row of icon buttons
  (Like, Save, Share, Comment, I built it) with the more menu at its end;
  one row at every width: Like says its word from 600 px, Save is its
  icon alone (its word in its tooltip and its name; sitebold, 2026-11-23:
  with its word the row wrapped at 1280). `api/share.js` `actionBar`,
  `web/model-page.js`.
- **Share's sheet** (docs/SOCIAL.md U14 and section 7): `dialog.share-sheet`,
  the site's dialog made wider for the embed code, the same on every page
  with Share (a model's, a set's, a person's, your own, a collection's, the
  challenge's): the page's link (selected as it opens) in a `.copy-row`
  with Copy beside it (under it on a phone), Copy link the primary; then
  `.share-to`, "Post it to" and a `.cta.ghost.small` link to each
  network's own share page (Reddit, Bluesky, Pinterest where there is a
  picture, X, Facebook, Email), each opening in a new tab, nothing of
  theirs loaded until one is pressed; then the embed code where the page
  has one, its own `.copy-row`; what was copied or opened said in the
  sheet's own `.said` status line, since the toast is behind a modal
  dialog for a screen reader too; More ways to share (the phone's own
  sheet, given the link) only where the browser has one; Close, and
  Escape, back on Share. One renderer, `web/card.js` `shareSheetHtml`, drawn
  by the server's pages and by `web/share-sheet.js` `sheetFor` for a page
  that draws itself; `web/share-sheet.js` makes it work. A model's page
  names its oEmbed (`/oembed?url=`) in its head, so its bare link becomes
  the embed in a page that reads oEmbed. The embed (`/m/<id>/embed`) loads
  `web/theme.js` as every page does, so it is in the theme its viewer chose
  where their browser lets a frame read the site's own storage, else their
  device's; `<html data-embed>`, so it never asks their account. Its
  picture, saying View in 3D (`.go`) and the way into the 3D view there in
  the frame as on the model's page (docs/SOCIAL.md section 7, item 4:
  `main.embed`, `web/embed.js`; the view edge to edge over the picture,
  no edge or corners of its own; nothing of it fetched until asked, the
  same budget and touch rules), then a bar: the name and credit (a link to
  the model's page) and Build it, `.cta.small`, the guided build at step 1
  as the model's page's is. Every link opens a tab of its own
  (`<base target="_blank">`), the 3D view's Open in the app too: the app
  cannot run in a frame.
- **An object's page** (pagekit, 2026-11-23, the owner on a model's page:
  "the comments section should be the second subtab ... drastically
  improve the ui/ux patterns ... across the entire site so everything looks
  far more organized and intuitive"): a model's, a set's, an LDraw
  model's, a collection, a challenge and a Talk thread are one
  pattern, the way Printables and MakerWorld lay theirs out. A person's
  page is not an object's page: the person heads it across the page and
  their work fills its width (profilepolish, below).
  - Layout: `.obj-layout`, a grid of the page's main part and its aside.
  - The aside: `.obj-aside`, a `--panel` card at 360 px (380 px from
    1200 px), sticky under the header at 900 px and up, and the page's
    head under 900 px. It holds:
    - the title, `h1.obj-title`: 24 to 30 px, two lines at most, the
      whole name in its `title` when long;
    - who made it;
    - ONE primary `.cta` and, at most, one `.cta.ghost` second;
    - Download and the rest in More;
    - a social row of icon buttons (Like, Save, Share);
    - one quiet line of facts, `.obj-facts`, dot-separated.
  - Its parts are tabs (`api/_tabs.js` `tabsHtml`, `web/tabs.js`
    `startTabs`):
    - The row is `.tabs.obj-tabs[role=tablist]` of `a[role=tab]`, each
      `href="#key"`, with its count in `.n` once there is one.
    - Each panel is `[role=tabpanel]`, labelled by its tab, `tabindex=0`
      and `hidden` unless chosen, all in `.obj-panels`.
    - Only the chosen tab's panel shows.
    - A press, the arrow keys, Home and End choose a tab, and focus
      follows.
    - The address carries the key (`history.pushState`, none for the
      first tab), so a link to `#comments` opens on Comments and Back
      goes to the tab before.
    - A link to anything inside a panel (`#comment-12`, a fact's
      `#versions`) chooses that panel's tab. An address naming no tab
      (Skip to content's `#main`) leaves the tabs as they are.
    - With no script, site.css shows the panel the address names
      (`:target`).
  - An empty tab is one line, `.obj-empty`, with its way in, never a
    block of its own. On somebody else's page a tab known to hold nothing
    is not offered at all (a dead end, and one more address to crawl);
    with nothing in any, Models alone says what goes there. One section
    left is no row of one tab, which would do nothing when pressed: it is
    that section's heading and count (`h2.work-head`); two or more, the
    tabs. On your own page every tab stays, its line an invitation that
    says what to do.
  - A profile's tabs are pages (`?tab=`), so they are a `nav` styled
    `.obj-tabs`, not a tablist.
- **A model's page** (`/m/<id>`, `web/directory.css`, docs/SOCIAL.md U4):
  an object's page (above).
  - `.media`: the picture, 16:10 on a laptop, so the tabs under it are on
    an 800 px window's first screen. Under it, `.media-strip.scroller`, a
    row of thumbnails; the one shown large is `aria-current` and edged in
    `--accent-edge`.
  - `.side`: its aside, sticky beside the picture.
    - The title; the designer with Follow.
    - Build it, then Open in the studio with its second half, With your
      Claude.
    - The action bar `#marks` of Like, Save, Share and More (Download
      first in More).
    - Its facts as pills, and the lines of what it came from.
  - `#page-tabs`, its tabs in order:
    - Overview: its words, tags and licence, and the public collections
      it is in;
    - Comments;
    - Parts;
    - Builds;
    - Remixes;
    - Versions, once there are two.
  - Comment and I built it are no longer buttons: their tabs carry those
    counts.
  - Its Parts (`.parts`, docs/SOCIAL.md, site278): the count in a `.note` ("N parts in M lots"),
  `.parts-bar` (a `.segmented` Colour · Kind, then the shops' lists as
  `.cta.ghost.small` links that download), and `ul.lot-list`, a row a
  colour or kind (`li.group`: its swatch, name and count) over a row a lot
  (`li.lot`: `.pic`, its 48 px picture on `--picture-ground`; `.what`, the
  name and `.meta`, number and colour, each one line that ends in an
  ellipsis; `.qty`), every row 60 px so the space the list takes is kept
  before it comes; a colour's swatch is an inline `svg.swatch` filled with
  the brick's own colour, which is the model's, not the site's. The
  public collections it is in (docs/SOCIAL.md U11) are a fact `a.pill`
  ("In 2 collections") and `.in-lists` at the end of Overview, a
  `.list-cards` of their covers, each saying whose; neither while it is in
  none. Its
  comments (docs/SOCIAL.md U8) are threads: each comment a `--panel` card
  with its writer's 40 px avatar beside it, Designer (`.pill`) on the
  owner's and its step as `a.pill`, then `.replies` under a 2 px `--line`
  rule, each reply with the `.small` avatar and no card of its own, and a
  reply's box (`form.reply-new`, a field and `.cta.small` with
  `.cta.ghost.small` Cancel) under the thread. What it is based on
  (docs/SOCIAL.md section 7, item 5) is `ul.from.based-on` under the remix
  line, a line each in the remix line's words and size, its link the set's
  page or the work's address; its designer's Say (or Change) what it is
  based on is a `button.link` in a `p.from` under them, and opens the
  site's dialog (`dialog.report.bases-dialog`): a boxed `fieldset` a row
  (How, a set's number or a link, and for a link its title, author and
  licence), Remove at the row's start, Add another under them up to three,
  then Save and Cancel; what is wrong said in the dialog's `.said`. A
  set's page lists the gallery's models based on it as Based on this set,
  a `section.next` with `.models.scroller`, before More <theme>.
  A comment's `@handle` (docs/SOCIAL.md section 7, item 6) is `a.mention`
  in its words, a link in the words' own size at weight 600, to the person's page
  with their name as its title. `@` in the comment box or a reply box opens
  `ul.mention-pick` under it, a menu's panel (`--panel`, `--line-strong`,
  the menu's radius and shadow) of up to six people, the name in bold and the
  `@handle` small; the one chosen by the arrows, or under the pointer, is
  `--panel-hi`. The box stays a textbox of several lines (a combobox is
  one line): `aria-autocomplete="list"`, `aria-controls` the list, its
  `aria-activedescendant` the one marked, and a `.visually-hidden`
  `role=status` says how many are offered. Escape closes the list and
  nothing else.
- **An LDraw set's page** (`/library/<id>`, library333) is a model's page,
  drawn by the same `sharePage`: its `.crumbs` the LDraw library and its
  theme; Open in the studio the column's `.cta` (the app opens it as its
  Library does); an action bar of Share and More alone (Download first in
  More), its sheet with no embed; its facts as pills, the theme and year
  `a.pill` links back to the shelf; Overview and Parts its only tabs; more of
  its theme as `.models.scroller`. `/library` is the gallery on its Sets
  tab (below): Filters and a `.pills.scroller` of themes its bar of filters.
- **A page to browse**: the gallery, one page (browse, 2026-11-02, the
  owner: "one is just a tab in another... they should be like filters
  too, not loading actual separate pages"), as Printables' and
  Thingiverse's Models, Makes and Collections are tabs of one page. Its
  tabs, Top · New · Following · Builds · Collections · Sets, switch in
  place (`web/gallery.js`; each list its own module: `models.js`,
  `builds.js`, `collections.js`, `library.js`): the same header, the same
  search (it searches the tab it is on and keeps its words from tab to
  tab), the bar of filters showing only the tab's own (`data-list`, said
  by `html[data-tab]`), one grid, `#models`, of one card (a model, a set,
  a build's photo, a collection: `.model`), and one pager. Each tab is at
  the address its page had (`/gallery`, `?sort=newest`, `?following=1`,
  `/builds`, `/collections`, `/library`, each in `/de/` and so on), put
  with `history.pushState` so it can be sent and reloaded, and Back
  returns to the tab and where it was scrolled; `/builds`, `/collections`
  and `/library` are copies of `web/gallery.html` that
  `tools/browse_pages.py` writes, each with its own head and its tab
  marked. A band across the window (`.browse-band.halo`, lit as a landing
  page opens) holds its head (`.gallery-head`), the title and a `.lede`
  under it with the search beside them, which "/" focuses from anywhere
  but a field (said by a `kbd.hint` on the field until it is used; under
  600 px the lede and the hint are left out and the search sits beside
  the title) and the tabs, a `.scroller` on a phone, never cut, with
  Top's time (`#window`) at their end, and under 600 px in Filters so
  they have the row to themselves; then
  **the bar of filters** (`.toolbar`), Filters and the kinds, the themes
  or the collections' orders as a `.pills.scroller.inset`, sticky under
  the header over the whole list (on Builds only a line, which scrolls
  away),
  on the page's ground carried to the window's edges, with the header's
  edge under it once stuck (`data-stuck`). Under it, `#chips`: each filter that is on (a tag,
  an order other than the tabs', a size, how it was made, a box ticked)
  a pill to let go of, and Clear all once there are two. A search asks
  200 ms after typing stops, and the cards it will replace step back
  while it is asked (`[data-browse="asking"]`). Its styles are the
  page's own `<style>`, so it waits on no sheet more before it is drawn.
- **Toast**: `web/kit.js` `toast("Link copied")` (made in `web/toast.js`):
  one line at the foot of the screen, in the page's colours the other way
  round, read out (`role="status"`, on the page empty from its load, since
  a screen reader reads a region's change and not a region that arrives
  already speaking), gone in 2.4 s. With an action, `toast(words,
  {action: {label, run}, focus, back})`, it is a snackbar (`.toast.act`):
  what was just done, a link to where it is changed again, and the action
  (Undo) as a bordered button in the toast's own colours; it takes the
  pointer, stays 8 s and while it is pointed at or holds the keyboard (4 s
  more once left), Escape puts it away, and the keyboard goes back to
  `back` if it was in the toast. `ended(pressed)` is told once when it
  goes, pressed or not (a newer toast ends it), so an act that waits on
  its Undo (deleting a list) happens then and not on a timer of its own.
  The beta bar's × is the first.
- **Own, Want and Save** (`web/card.js` `keepHtml`, `web/keep.js`,
  docs/LISTS.md): `.keep`, a split pill over a card's picture's foot,
  right: the main half Own (a set) or Save (a model), its icon a plus
  then a check (a filled bookmark for Save), the accent edge when
  pressed (`aria-pressed`; the words never change, so a voice names what
  it sees), ×N when more than one is owned; the chevron opens the lists,
  with a dot when the thing is in one. In a compact grid, and in a phone's
  two to a row, only the icons. With a mouse it comes over the picture as
  the pointer or the keyboard reaches the card, and stays while the thing
  is kept or in a list (sitepolish); on a touch screen it is always there,
  and each half's room is a finger's 44 x 44 from the pill's middle out
  (over the picture on a card; on the model page's row, whose neighbours
  are 4 px off, each half is drawn 44 wide). Its halves carry its corners,
  so their room can reach past it. Every keep is in a toast with Undo. A set's page has the same as `.keep-bar`, three ghost `.cta`s: Own,
  Want, Add to a list.
- **A thing's lists**: `dialog.keep-panel`, a popover by the button that
  opened it (a sheet at the foot under 600 px): its name, a `label.choice`
  box for each built-in (I own it with − n + for how many, I want it, or
  Saved) and each list (its note public, only you, taken down), New list…
  inline (a name, Public, Make it, Cancel), Manage your lists, and a
  `.said` status line. A box saves as it is ticked. It closes on
  Escape, ×, a click outside, and keeps the keyboard where it was.
- **Your lists** (`/lists`, `web/directory.css`): `.lists-layout`, a
  240 px `nav.lists-rail` from 900 px (the one shown marked with the
  accent edge, as Settings' sections) and a `select` above under it; a
  list's head (`.view-head`: kind, name, words, counts and who sees it,
  its actions), `.list-tools` (Newest first · Your order as a
  `.segmented`, Select), a sticky `.bulk` bar while selecting, the cards
  with `.moves` arrows in your order, and `dialog.lists-dialog` for New
  list, Edit and Add sets.
- **Beta bar**: `aside.beta-bar` (`web/betabar.js`, asked for by
  `web/theme.js` on every page while the beta is open): one quiet line of
  words on the page's own ground (onecta, 2026-12-06: its three pills in
  three styles read as a debug strip). For a mouse it is at the page's
  top, over the header, the whole width, centred, 32 px
  (`--betabar-row`), in a room the page holds from its first frame
  (`:root[data-betabar]`, set by `web/theme.js`), so it covers nothing and
  moves nothing as it comes. The room is held only where the page says the
  beta is open (`<meta name="brickworks-beta">`: a server page writes it,
  and the deploy writes it into every file page, `tools/web/beta_stamp.mjs`)
  or this browser heard so last; never on a guess, which let a 32 px room
  go on every first visit while the beta was off (pagefinish). A page's
  word holds for a day from when it was read; a file page with no deploy
  since asks again. It scrolls
  away with the page (floating, it
  covered the home's first post; docked at the foot, whatever reached the
  fold; pagebar, 2026-11-23). On a phone, and wherever a finger works
  (`pointer: coarse`), it holds none of the top: it is the page's last
  line, under the footer, each part a finger's 44 px. Its parts: a dot and
  "Open beta" (`a.beta-name`, to /beta), Report a bug (`button.link`),
  Join the beta (`a.link.join`, in `--accent-ink`) or a link that says
  you're a tester, its check in `--green`, and an `.icon-btn` × that
  hides it in this browser until it is shown again (bugbar, 2026-11-13;
  before, for a day with nothing said). The × says so in a snackbar (the
  Toast, with an action): "Beta bar hidden. Show it again in Settings."
  (signed in, "Report a bug is in your account menu." after it), Settings
  a link to `/settings#beta-part`, and Undo, which brings it back with
  the keyboard on its ×. Settings' Beta row has the `.choice` "Show the
  beta bar on every page" (signed out, a row of its own under the
  sign-in), as it stands, shown or hidden at once with no reload and the
  other tabs following; `localStorage` `brickworks.betabar.hidden` is
  `"off"` while hidden (a number is a day's hiding from before, kept to
  its end). Report a bug never needs the bar: the account menu and Menu
  have it for everyone while the beta is open, and the footer has Send
  feedback. It rises and fades in after the page is drawn
  (none with reduced motion). On a phone its badge says Beta, its parts
  sit closer and a tester's has no third part; still too wide for the
  window (a small phone, a long language), `.tight` drops the badge and
  keeps Report a bug, Join and × whole. While shown, `<html data-betabar>`
  lifts the toast over it and pads the footer, so nothing ends under it.
- **Site notice**: `aside.site-notice` (`web/notice.js`, asked for by
  `web/theme.js` on every page but an embed's card and the consent page):
  what the owner set in the console (`/admin#switches`), a card floating
  at the window's foot, at its right (the beta bar is at its left), over
  the page and moving nothing in it (Steady loads). Its words as one
  paragraph in `--t-small`, its left edge 4 px of `--accent-edge` (news)
  or `--bad` (`.warn`, a warning), and an `.icon-btn` × that hides that
  notice in this browser (`localStorage` `brickworks.notice.hidden`, its
  id); a new notice shows again. Its words are the page's language's
  where the owner typed them (German, French, Spanish), else English:
  never a machine's translation. The last one heard is kept
  (`brickworks.notice`), so the next page shows it at once, and asked
  again (`/api/plans?op=notice`, a minute at the CDN). On a phone it is
  the window's width less its gutters, centred; under 900 px, with the
  beta bar shown, it sits over the bar. While shown, `<html data-notice>`
  pads the footer. It rises in as the beta bar does.
- **Install offer**: `aside.site-notice.install-offer` (`web/push.js`,
  homescreen): the site notice's card, in its place, from a person's
  second visit, never the first: its words as a paragraph (`.words`) over
  an `.actions` row at the card's end, `.cta.ghost.small` No thanks then
  `.cta.small` Install (the browser's own dialog); on an iPhone or iPad
  the words say Share, then Add to Home Screen, and the one button is OK.
  Escape puts it away for the page. No thanks is kept in the browser
  (`brickworks.install`) and said in the toast with a Settings link and
  Undo. Never while the owner's notice is shown, nor on /settings (which
  has Install Brickworks under Notifications) or the offline page. While
  shown, `<html data-offer>` pads the footer.
- **More menu**: `details.more-menu`, an `.icon-btn` summary with the
  more icon and the header Menu's `.menu-list` panel of links and
  buttons (Report it, Takedown requests), opening along the row from the
  button's start (`.end`: back from its end, at a row's end). It opens with no script;
  `web/kit.js` closes it on a click elsewhere and on Escape. The gallery's
  Filters is one too, its summary a `summary.pill` with the filter icon
  and how many are on, its panel the fields of a search.
- **A person's page** (`/u/<handle>`, `web/directory.css`, docs/SOCIAL.md
  U5; profilepolish 2026-12-28, the owner: "more elegant and more
  organized"): the person across the top and their work under them at the
  page's width, as a builder's page is on every site that has one.
  - The banner (`.banner`, a model's cut-out on `--picture-ground`) when
    they chose one, the avatar over its foot.
  - The head (`section.profile-head`, a region named About <name>): a
    `.huge` avatar; `.who` with the
    name at `--t-title`, one quiet `--t-small` line of handle, role and
    since, the bio (64ch), their links, `.numbers` as one quiet line of
    counts in `--ink-soft` (each `<b>` and its word, hidden at none, a dot
    after each but the last shown so a wrapped line starts with a count;
    words, not links: a finger could not hit one in a wrapped line) and
    `.pills.awards` (28 px pills that wrap; under 700 px one line from the
    first paint, the rest behind "+N", `web/card.js` `fitAwards`); `.acts`
    at its end, its width held from the first paint: Follow, the page's one
    yellow (Edit profile on your own), Share and More. Under 700 px the
    avatar (64 px) beside the name and handle, the rest under them on the
    4/8 px steps, then `.acts`.
  - The work: `.tabs.obj-tabs` (Models · Builds · Lists · Collection ·
    Likes, each a page, those that hold something; one left is its
    heading, `h2.work-head`), then the tab. Models is the gallery's `.models`
    grid, its first card on page 1 drawn large when nothing is pinned
    (`.models.led > .model.lead`, `cardHtml`'s `lead`: two columns and two
    rows from 600 px, across a phone's two; however few, so a lone card
    never sits at half a phone's row, and under 600 px the last card alone
    in its row takes the row), the person's own name left off their cards
    there; `.pinned` (a `.models.scroller`) first when they pinned some.
    Under 700 px the tabs sit closer (8 px each side, no gap), so four and
    their counts fit across 390 px in German.
  - Then `section.follows` and More like (`.alike`), each its `h2` and
    one quiet line over a rule, then `.person-row`s under rules on the
    work's grid: whom they follow in its 2, 3, then 4 columns (the whole
    row a link: avatar, name, handle), More like two to a row from 900 px
    (each over two columns), with Follow; each row's line one line, cut
    with an ellipsis. The head's bio and lines wrap `text-wrap: pretty`.
  - Two cards of its own: `.list-card` (a collection, its cover) and
    `.build-grid` (photos of builds in columns, any shape).
- **A collection's cover**: `.mosaic` (`web/card.js` `mosaicHtml`), up
  to four of its models' pictures kept wide (one whole, two one over the
  other, three a wide one over two), 4:3 whatever its pictures' own shape,
  "No pictures yet" with none. On a `.list-card`, a collection's card and
  at the head of a collection's page.
- **A collection's card** (`.model.collection-card`, `web/card.js`
  `collectionCardHtml`; the gallery's Collections tab): the model card's
  shape, so the tab reads as the gallery does: its cover in the `.frame`,
  its name the link to `/c/<id>`, whose with their avatar, how many models
  and followers (hidden at none), and Follow (`web/follow.js`) on its own
  line under them.
- **A collection's page** (`/c/<id>`, `api/people.js` `listPage`,
  docs/SOCIAL.md U11), headed as a playlist's or a board's: `.list-head`,
  its `.cover` beside `.who` (the `.eyebrow`, the name, whose and when in
  `.handle`, its words, `.numbers`: models and followers, each hidden at
  none) and `.acts` (Follow as on a person's page, `.cta.ghost.follow`
  with `data-follow-list`, its words in `.said`; Share; More with Report
  it); on a phone the cover across the top at 2:1. Then its models as
  `.models`, or a `.state`. Since pagekit (2026-11-23) an object's page:
  `.list-head` is its `.obj-aside` (the cover over its name, whose, its
  words, numbers, then Follow as the one `.cta`, Share and More, with
  Download as CSV first in More), its models `.obj-main`; on a phone the
  aside heads the page, the cover 112 px beside its name.
- **Achievements** (`web/card.js` `awardsHtml`, `levelName`, docs/SOCIAL.md
  U13 and section 7): `ul.pills.awards` after a person's `.numbers`, the
  two in one `.standing` row that wraps (beside them on a laptop, under
  them on a phone), on their page and on your own, each `li[data-award]`
  a `.pill` with the award icon (16 px, at its words' height) and its
  name, what it means as its title; a challenge won is `a.pill.new` to the
  model that won it, then a level a track (`data-level`), named by the
  number it took ("Designer · 10 models", "Built · once", "Builder · first
  build") with "Level 3 of 6: 12 models listed in the gallery" as its
  title. The highest first; none at all, no row.
- **Your achievements** (`/profile?tab=achievements`, `web/profile.js`,
  `.achievements-list` in `web/directory.css`): a tile a track, as
  `.earned`'s are (`--panel`, `--line`, `--r-3`), in a grid of 260 px
  columns: the award and the level's name as an `h3` at `--t-h3`, "Level
  3 of 6" at `--t-tiny` in `--ink-faint`, a 6 px `.reach` bar (`--line`, filled
  in `--accent-edge`, hidden from a screen reader: the words say it), the
  number in words, `.to-next` in `--ink` ("13 more to reach Designer · 25
  models.") and `.how`, the way there, a link where a page helps. A track
  not begun is dashed on no panel.
- **A challenge** (`/challenge`, site357; laid out as the best contest
  pages are, challengepage 2026-11-13): a `.page-hero` whose
  `.challenge-top` is two columns from 900 px. On the left a status
  `.badge` (`.good` Open, `.accent` Opens soon, plain Ended) beside the
  `.eyebrow`, the name, the brief as the `.lede`, the rules Brickworks
  checks as `.ticks` in a `.rules-box`, and one primary `.cta.big` (Enter a
  model) beside Share as `.cta.ghost.big`. On the right `.challenge-clock`,
  a panel edged in `--accent-edge`: what it counts to, a `.countdown` of
  four boxes (days, hours, minutes, seconds; the number at `--t-h1`,
  tabular), the days and how far through them as a `.reach` bar, and
  `.numbers` (entries, designers, votes once counted; a nought never
  said). Under the hero, a column at `--s-8`: once ended the winners first
  (`.winners`, two tiles a row from 600 px, each its `.winner-h` line, the
  award in a `.glyph`, over the winner's card lit in the accent); the
  entries, their groups as `.tabs` with counts and the order as a
  `.segmented`, the line over the cards saying your vote, then the
  gallery's cards in `.models` with each card's vote line at its foot (a
  `.badge` Winner, Your vote, Your entry, or `.cta.ghost.small` Vote, asked
  once in a `dialog.report`); How it works as three `ol.steps` and two
  `details.qa`; Coming next and Past challenges. Under the head its parts
  are an object page's tabs (pagekit): Entries (the winners first once it
  ends), How it works (with Coming next) and Past challenges, each tab
  shown once its part has something; each part's `h2` kept for a screen
  reader only, the tab naming it.
- **A challenge, between months** (`/challenge`, docs/SOCIAL.md U12):
  under the one shown, Coming next (`#next`, a `.next-one` panel: an
  `.accent` badge of the day it opens, its theme and days) and Past
  challenges (`#past`, a `.models` grid of `article.model.past-card`: a
  `.mosaic` of its winners' pictures, its name a link to its own page, its
  days and entries, each winner named with the award icon). Its own page
  (`?id=N`) is the same page under the `.crumbs` back to the hub. With no
  challenge, the hero says so and offers Start building; with none at a
  number, This month's challenge; when it did not load, Try again: each in
  the hero's own actions, never a dead end.
- **Your profile** (`/profile`, `web/profile.html`, docs/SOCIAL.md U6):
  your page as a person's page draws it (the same `.profile-head` across
  the top, its `.who` holding the bio, links, `.numbers` and awards, then
  `.pinned` and `.tabs`), with Edit profile, Settings, Share and More in
  its `.acts` (under 700 px Settings is its gear alone, a 44 px button as
  Edit profile is, its name kept
  for readers, so the four are one row in every language); the tabs
  Models · Builds as everybody sees them,
  then Saved · Sets · Insights, which only you see, each a `?tab=` of its
  own. Insights (`web/designs.js`, insights2) sets each number against the
  30 days before: the `.earned` tiles, the change as words in `--green`
  (up), `--bad` (down), `--accent-ink` (none before) or `--ink-faint` (no
  change, and "Counted since" where a window was counted under 30 days), two
  dropdowns in a `form` (which kind, and the order), the kind's weeks as
  the console's chart (`--viz-1` columns on a `--viz-grid`, a `.tip`, one
  Tab stop, its numbers in a `.table` under As a table), and each model's
  weeks as a line in `--ink-faint` (3:1 and more; `--viz-muted` is 2.6:1 on
  white) ending in a `--viz-1` dot (`role="img"`,
  its numbers in its name). Edit profile is a `dialog` of the site's fields; signed in with no
  profile, the same form is in the page with its two fields, name and
  handle. `/settings` is one `.settings` panel: Profile, Appearance, Email,
  Privacy, Claude, Sign out, Delete account.
- **The account menu** (`web/follow.js`, docs/SOCIAL.md U7): signed in,
  your avatar in the header (`summary.account-btn`, 36 px) with what is
  new for you as the header's `.count` over its corner, opening a
  `details.more-menu.end.account-menu` with the header Menu's panel: who
  you are (`.menu-who`), your places (`.account-part nav`: Your profile,
  Notifications and Your feed each with its `.count`, Saved, Settings,
  Send feedback, and while the beta is open Report a bug for everyone,
  `a[data-report-bug]`, its dialog over the page), the theme, for the
  site's owner alone Admin (`.menu-owner`, the gauge icon before its name,
  under a line, to /admin; drawn only from op=feed_count's `admin: true`,
  which nobody else is sent) and Sign out (`.menu-list > .sign-out`). At a phone's width
  Menu's summary is the avatar and its panel holds the site's links, then
  the same. Open, the avatar is ringed in `--accent-edge`, and the panel
  is over the beta bar and never taller than the window: past it, it
  scrolls in itself, so Sign out is always in reach (the header is sticky,
  and the page's own scroll never brought it up).
- **Notifications** (`/notifications`): the one head (Mark all read in
  its `.page-acts`) and list layout, `ol.list-rows.notices` of `.list-row
  .notice`, one a model: its 4:3 `.row-pic`, its name as the `.row-title`
  (an `h3`), and `.lines`, each a link with an avatar (who did it) or an
  icon (likes, a challenge's end, a level reached, a challenge opening),
  `.what` its words, a New `.pill`, a quote and the time. The levels you
  reached are a row of their own, "Your achievements", the award icon at
  40% in its `.pic.award` where a model's picture is; each challenge you
  heard of is one too, "Challenge: <title>", the brick icon the same way
  in its `.pic.challenge`. Not opened yet: `.unread`, edged in
  `--accent-edge` with a `.dot`. `/notifications` and `/feed` share one
  `.tabs` row on the band's foot, each tab's count in `.n`, hidden at none.
  Its aside (listkit, 2026-11-23), as the feed's designers are beside its
  posts: Show, the list's kinds (All, Comments, Remixes, Builds, Mentions,
  Achievements, `?kind=`) a line each with how many groups have it, the
  one shown lit, filtering the rows in place (under 900 px the site's row
  of chips, `.pills.scroller`, first under the head's tabs and kept under
  the header as the list scrolls, the gallery's toolbar's way, the card
  and the link after the list); "Your achievements" as a
  card, the group's row without its frame and its newest two levels (in
  the list, every level, while Show says Achievements); and where to
  choose what you hear of.
- **The feed** (`/feed`, docs/SOCIAL.md U9): the one head and list
  layout, its posts `ol.list-rows.feed-list` of `.list-row.feed-row`: the
  avatar as `.row-face`, `.what` the sentence with who and the thing's
  name as links and a New `.pill` (the row `.new`, edged), what they said
  as `.row-said`, the `time`, then the thing under the words (`.row-card`):
  the model's card (`.model`, the one renderer) or `.feed-photo`, the
  photo of a build in a panel with its model under it. The aside
  (`.list-aside`) is designers to follow (`.people-list`, each a
  `.person-row`: avatar, name and their best models, Follow as
  `.cta.ghost.small`); Latest on Brickworks (`.latest`: the gallery's
  `.models` and a `.build-grid`) after the posts when the feed has nothing
  of its own, its empty state a `.state` saying why (signed out, with Sign
  in; following nobody; nothing in 90 days); Older is the `.pager`.
- **A person to follow**: `.person-row` in a `.people-list` (`site.css`,
  so any page's dialog has it): the avatar (`.face`), the name and their
  best models (`.names`), Follow as `.cta.ghost.small`, and what Follow
  said under them (`.said`). The feed's designers and First steps.
- **First steps** (`web/first-steps.js`, docs/SOCIAL.md U10): after a
  first sign-in, the site's `dialog` made wider (`dialog.first-steps`),
  its step counted in the `.eyebrow`, one step at a time: the profile's
  two fields under a `.big` avatar made from the handle (`.face-row`),
  the gallery's kinds as button pills, then a `.people-list` and six
  cards (three to a row, two on a phone). The primary button first, Skip
  as a secondary one.
- **The kit page**: `web/_kit.html` (at `/_kit` when the checkout is
  served, never published: `tools/site.py` leaves out a name that starts
  with "_") shows every component once, drawn by `web/kit.js` and
  `web/card.js`, so `design_flow.mjs` judges what no page uses yet.
- **Settings**: `.settings`, a panel of `.setting` rows, what a setting is
  (an `h2` under the page's `h1`, and a line) and its control beside it, under it on a phone;
  `.wide` takes the whole row. What cannot be undone is `.setting.danger`
  and its button `.cta.ghost.danger`, in `--bad`.

## Docs

The documentation at /docs (2026-10-29, the owner: "an advanced 'docs'
page with best practice ui/ux pattern") is made by `tools/docs_site.py`
from the Markdown in `docs-site/`, with the shell's header and footer, and
laid out by `web/docs.css`: the pages list down the left (`.docs-side`,
folded behind **Browse the docs** under 900 px), the page in the middle
(`.docs-article`, 760 px of words), and what is on this page down the
right from 1200 px (`.docs-toc`, the section being read marked with the
`--accent-edge`). Its own pieces, on the scale like everything else: keys
(`kbd`, a cap each, a gesture in words beside them), a block of code
(`.code`, a Scroller as a box, with Copy), a callout (`.callout`, its
edge `--focus` for a note, `--green` for a tip, `--bad` for a warning:
site.css's since site356), a
table, a Scroller in its frame (`.table`), a picture of the app
(`.shot`), the start page's cards (`.docs-cards`), previous and next
(`.docs-pager`, each naming its part of the docs), and search
(`dialog.docs-search`, Ctrl+K or `/`). Since site359 (2026-10-29) each
page's head (`.docs-head`) says its part of the docs as an `.eyebrow`;
the start page's is lit and opens on a search as wide as its words
(`.docs-search-open.big`); the pages list stands apart on a line of its
own, the page being read on the accent's soft ground; code, tables, the
start page's cards and previous and next are raised panels with the
system's edge of light; and `.docs-help` under every page says where to
ask.
The site's buttons, pills and dialog are site.css's. `tools/web/docs_flow.mjs`
looks at it at 390 and 1400 px in both themes.

## Motion

Every control and card answers the pointer (site275, 2026-10-26; site273
found two transitions on the whole site, both the toast's). All of it is
in `site.css` "motion", by kind, so a page adds none of its own:

- **Ease, not snap**: `.cta`, any `button`, `.icon-btn`, `.pill`, a tab,
  a `.segmented` button, the header's links and Menu, a menu's items, the
  footer's links, a field, `.model`, `.list-card`, `details.qa` and a
  strip's thumbnail change colour, ground, edge, shadow, transform and
  brightness over `--motion` (150 ms) on `--ease`.
- **A press sinks**: `:active` scales a button, an icon button, a button
  pill, a segmented button and Menu to 0.97 (a primary one a shade darker
  too), a card to 0.99; a tab and a menu's item take the panel's ground.
  For a finger as much as a mouse: a phone shows no hover.
- **A card lifts** 2 px under a mouse (`@media (hover: hover)`), never
  under a finger, where a hover sticks.
- **Opening**: a `dialog` rises and fades in over `--motion-open` (180 ms),
  its backdrop fades; a menu (`details[open] > .menu-list`: Menu, More,
  the account menu, Filters) drops 4 px and fades in.
- **Drawn at once**: a press that marks something (a card's like, a
  model's Like, Follow) is drawn as pressed when it is pressed, then as the
  server says; if the server refuses, it is drawn back as it was and says
  why (`.marks-said`, Follow's `.said`, the toast on a card).

## Steady loads

Nothing moves once it is drawn (site275; site273 measured layout shifts of
0.12 to 1.17 on 13 of 24 page states). The check: CLS under 0.02 at load
and after scrolling, every page at 390 and 1280 px.

- **`main` fills the window** under the header (`--head-h`), so the
  footer starts at the window's foot on a short page and never comes into
  view while a page's script is still drawing.
- **A skeleton holds a script's place** (`.skeleton`): what a script draws
  from an answer is in its place at about its size before the answer, as
  the site's own panels and cards with `.bone` bars in `--panel-hi`,
  breathing slowly. A card's is `.skeleton-card` (`web/card.js`
  `skeletonHtml`, the same markup in a page's HTML), not a `.model`, so
  nothing that counts cards counts it. Its bars are a typical row of
  cards' words: a name of two lines, the designer's line (two lines on a
  card under 190 px wide, where their name and the model's size wrap: a
  container query, as a Scroller's row holds cards 180-300 px wide)
  and one line of what it has. As many as the cards it stands for: five
  skeletons in a row that scrolls spread wider and taller than its eight
  cards. `card_check` fails a page's copy that is not `skeletonHtml`'s.
  When the answer comes the skeleton
  is taken out whole and what came put in, in one frame: new, not moved.
  The gallery's first three rows (18 cards, three rows at six), the landing page's strip (eight), /profile (its
  head, tabs and cards; a tab drawn the first time), /settings (its
  panel), /feed (posts and the rail) and /notifications.
- **Drawn whole**: a page whose parts come from several answers (the
  gallery's cards, pick and challenge line; Settings' rows; your profile)
  waits for all of them and draws them together, rather than each as it
  came, each moving the others. What comes with them goes where it moves
  nothing: the gallery's challenge line is the grid's first row
  (`#feed > #challenge-line`), not a line over it, and a part the script
  only hides or shows is drawn at load as it will be (the gallery's
  filter count and tag chips start `hidden`; a model's "I built it" box
  starts shown).
- **Held, then drawn**: a model page's comments are asked after it loads;
  until then `#comments-hold` (`directory.css .comments-hold`, bones) holds
  their place at the height of a section with none yet and the box, and
  goes in the frame they are drawn in.
- **Out of sight, or pressed**: a list's next page that comes by itself
  (the gallery's, a screen ahead) is put in only while the end of the list
  is under the screen. Come while what is under the list shows (Put yours
  here, the footer), it waits, and Show more draws it at once: put in then,
  it pushed them down under a person's eyes (site277, CLS 0.51). Show more
  stays pressable while that page is on its way, and a press then draws it
  as soon as it comes. A band that comes late in the middle of a page (the
  home page's latest talk and its beta) goes in while the place it goes is
  under the screen or scrolled past, never while it shows; put in above,
  the page is scrolled on by its height where the browser keeps no anchor
  itself. Waiting only for under the screen, it never came on a screen tall
  enough to show that place at the top (1280 x 900, landfix).
- **Signed in at once**: a page that is yours (/profile, /settings, /feed,
  /notifications) knows from the session kept in this browser that you
  are signed in, so it never says "Looking for your sign-in…" while it
  asks; it shows your page's skeleton.
- **Under, not over**: what only one person sees on a page every visitor
  shares (a designer's own numbers on their /u/ page) is put under the
  page's work, where its coming moves nothing in view; or over what is
  there (a model's owner's Add a picture, `.on-picture`, on the picture's
  corner while it has no strip of pictures, where a strip shown for it
  alone pushed the page down).
- **Pictures**: every `img` has `width` and `height`. The first screen's
  are asked at once and first (`loading="eager" fetchpriority="high"`:
  `cardHtml`'s `eager`, the first `FIRST_SCREEN` (12) of a list the server
  draws, and in the gallery as many as its skeletons on the first screen
  at that width (18 at 1920); a designer's rows on the first screen once
  laid out (`designs.js`); a pinned
  row; the landing page's first feature; a collection's cover and the
  first four collection cards, `mosaicHtml`'s and `listCardHtml`'s
  `eager`; the first five of a model's strip); the rest are
  `loading="lazy"`.

## Accessibility

Every page is for a person on the keyboard alone and a person with a
screen reader too (docs/COMPETITIVE.md item 14, 2026-10-23). What the kit
does for every page, so a page need not:

- **Focus is never lost.** A button disabled while what it asked is done
  (Like, Follow, Send) loses the keyboard's focus to the page's body in
  the browser; `web/kit.js` gives it back once it is enabled again. What a
  press redraws (a comment's thread, your lists under Save) puts the focus
  back on the same control, and what a press takes away (Cancel a reply,
  Mark all read) puts it on what is left: Reply, the page's title.
- **Escape closes** a More menu, your lists under Save and a reply's box,
  back on the button that opened them, as it closes a dialog.
- **Names**: an icon button says its name and count; a card's like says
  which model ("Like Riverside Watchtower, 96 likes"); a comment's Reply
  says whose ("Reply to Jo Lindqvist"). Anything that scrolls sideways
  is named, and the keyboard can reach and scroll it (Scroller).
- **Targets**: every link and button 24 px at least (a card's name too);
  everything in the header and the footer 44 x 44 (the footer's links
  pad out to it); a link on a line of its own (a crumb, Older versions,
  a designer's name on a card or in a list, Version 1) 30-32 px, by
  padding that does not move the words (`site.css` "Targets"). A
  checkbox's target is its `label.choice`, which ticks it. On a touch
  screen (`pointer: coarse`) every target is 44 x 44 where a finger
  lands: a button is drawn that tall, and what keeps a smaller size (a
  pill, a designer's name on a card, a word that is a link or a button,
  a crumb, a link beside a head, a Talk row's board and Reply) gets a
  44-point box round its middle, an `::after` out of the flow
  (`site.css` "A finger's target"), so its row keeps its spacing. A row
  that scrolls clips what reaches past it: a scroller of pills has 6 px
  over and under them there. A row in a list of ticks or choices, a
  console table's row, a segmented choice and a notice's line are drawn a
  finger tall there; an avatar, a name or a title that is a link, Manage
  your lists and the like get the box round their middle. So does a link
  that is a line of its own (a heading of one link, a console section's
  way on, a callout's last line, the line under a row of cards), drawn as
  one box there so a wrapped one keeps it; a link inside a sentence is
  the sentence's (WCAG's inline exception). One target's box never lies
  over another's: where two met, the room between them grew (a notice's
  name and its first line, a card's name and its designer, a model's
  facts and the line under them). On an iPad the
  beta's strip keeps the phone's 48 px row. The sign-in code's boxes
  stay narrower than a finger on a phone (eight in its width): the code is
  one field, typed or pasted from the box that has the focus.
- **Reduced motion**: nothing moves. Every transition and animation is
  0 s (a skeleton does not breathe, a dialog does not fade, a card does not
  lift, a press does not sink), the toast does not slide, and the page
  does not scroll smoothly.

`tools/web/a11y_flow.mjs` (preview check `[a11y]`) runs axe-core
(`tools/web/axe-core`, vendored) on every page and state `[design]`
visits (`tools/web/site_pages.mjs`, one list for both) and fails on a
serious or critical finding; and it reads every control's name from the
browser's accessibility tree, failing on one that says nothing (none, a
bare number, a picture's file) and on a key page whose controls are not
there by name. At a touch width (a phone's, or one written `820t`, an
iPad's) it measures every target where a finger lands
(`tools/web/finger_targets.mjs`, the device walk's own measure) and fails
on one under 44 x 44; `--targets` judges only that.
`tools/web/keyboard_flow.mjs` (`[keyboard]`) does what
people come for with Tab, Enter and Escape alone, judging every stop's
focus ring.

What is left. Before this, axe made 246 serious findings on 58 of the
356 pages and states: 240 a card's name, a 20 px target on a phone; 2
/admin's tables, out of the keyboard's reach; and 4 a button under the
pointer, whose brighter hover axe cannot read (the check now moves the
pointer away). After, none; and of the moderate ones:

- **The embed** (`/m/<id>/embed`) has no `h1`, axe's one moderate
  finding: it is a card inside somebody else's page, a few links, and their
  page has the heading.
- **The app** (`/app`) draws its controls on a canvas: a screen reader
  reaches it only through the engine's own accessibility (Godot's
  AccessKit), which is item 14's other half and not the site's.

## The check

`tools/web/design_flow.mjs` (preview check `[design]`) visits every page
and opens every dialog, at 390 and 1280 px, light and dark, signed out and
signed in, and fails on what a person would notice: a visible control the
browser drew its own way, controls of one kind on a page that differ from
each other (the fields in type, height, corners, border or fill; the
buttons of one size), a page that scrolls sideways on a phone, a
scroller off its rules (Scroller), a count of
none shown ("0 likes"), an h2 or h3 drawn off `--t-h2` or `--t-h3`
(2026-10-26: red on a planted `.prose h2` at the h3's size), and any
rule in the page's stylesheets, its own style or a `style=""` with a font size, corner or colour off the scale
(named once, with its stylesheet). Against the site before the kit
(2026-10-22) it named 178 such rules (123 sizes, 43 corners, 12 colours or
fonts) and a quiet model's "0 remixes"; after, none.

    node tools/web/design_flow.mjs --out=shots/design

It needs no network and no account (`tools/web/design_stand_in.mjs`
answers the API and makes the server's pages from the checkout's `api/`).
`tools/web/theme_flow.mjs` (preview check `[theme]`) chooses each theme on
every kind of page at both widths, and fails on a reload, a theme not kept
across a reload or a new tab, or a single frame of a load in the other
theme.
Against the site before this, it fails the age question by name.
