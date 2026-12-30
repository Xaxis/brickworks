# Trademarks

How Brickworks writes about LEGO® bricks, and why. **This is compliance
with the LEGO Group's published Fair Play policy. It is not legal advice.**
Nobody here is a lawyer. Where the policy is silent we decided, under
"Decisions, 2026-10-13"; what is still open is at the end, under "For
counsel".

LEGO® is a trademark of the LEGO Group of companies which does not
sponsor, authorize or endorse this app. LEGO® Art, Technic, the Minifigure
and the Brick and Knob configurations are also trademarks of the LEGO Group.

## Decisions, 2026-10-13

The owner: "Nothing should be waiting on me! You're fully capable of making
the correct expert decision." These settle questions 1 to 4 and 6 of "For
counsel" below. They are what an expert in the field would do with what is
known today; anything that brings money in reopens them.

**1. The logo is replaced.** The old mark was a red brick with two studs.
The brochure names "the basic brick and the knobs" among the LEGO Group's
marks and says they are "not to be copied, depicted or used in any way
without the prior consent of the LEGO Group" [BR p.8]; the LEGO Group asked
Held der Steine to drop a stylised brick from his logo in 2019; and this
project's own earlier rule was "No stud-array pattern as a logo mark". A
fan tool can draw bricks inside the app; its badge is a different thing,
the one place where people read what we are. So the new mark is geometric
and owes nothing to a brick: a cube with one corner cut away, as a CAD
section shows a solid, in yellow, red and blue, with the cut a shade
darker. No brick silhouette, no studs, and it still reads at 16 px.
`web/icon.svg` is the one source; `tools/web/make_icons.mjs` draws the
favicons, the web manifest's icons and `assets/icon.png` from it (the
window, and the macOS and Windows icons Godot makes at export; the Linux
download carries `favicon-512.png`), and the desktop app's boot splash,
`assets/splash.png`. The site header (`.chip` in
`web/site.css`, and the sign-in page's own copy), the share card
(`tools/web/make_share.mjs`) and Help, About show it. The 404 page's wall
and the web app's loading wall (`src/boot/shell.html`) lost their studs for
the same reason: our own pictures draw no brick and knob (the loading wall
is a build again since, below). The home page's
hero is not the badge but a model built in Brickworks, the mark's shape in
189 real parts, credited "Built in Brickworks · 189 pieces" and opening in
the studio: content, as any build in the gallery is, and never called our
logo (hero3d, 2026-11-23). The web app's loading wall shows that same build
(bootbricks, 2026-11-29): its 189 parts coming down step by step as the app
arrives, drawn by our own Best render (`web/img/boot/`, from
`tools/site/boot_mark.py`), named "the mark's shape, built in real parts",
never our logo; studs on its parts are a build's, as in any render. The
header's mark, the favicons and the share card stay the geometric cube.

**2. The name stays: Brickworks.** A quick search on 2026-10-13 found no
live registration of BRICKWORKS for software or toys:

- USPTO 97709741, BRICKWORKS, Glen-Gery Corporation (a brick maker), filed
  2022-12-08, abandoned 2024. Its class 42 was interior design, not software
  (corrected by the 2026-11-03 screen below).
  (https://gleanmark.com/owner/glengerycorp, https://trademarks.justia.com/977/09/brickworks-97709741.html)
- USPTO reg. 4802624, BRICKWORKS, masonry contracting (class 37), live.
- USPTO reg. 7435871, BRICKWORKS DESIGN STUDIO, interior design (class 42),
  and BRICKWORKS SUPPLY CENTER (class 35), both Glen-Gery, live.
- USPTO 50062315, BRICKWORKS, CapFinancial Partners, ETF management
  (class 36), filed 2026-08-20, pending.
  (https://trademarkregistration.app/Trademark/Details/50062315)
- Brickworks Limited of Australia holds marks for building materials
  (class 19), and class 42 design marks (building and product design in
  Australia and New Zealand; interior design in the US through Glen-Gery,
  which it bought in 2018), with a class 9 application for publications.
  Nothing in class 28 and no software goods.
- An LDraw model viewer called Brickworks was on the Mac App Store, last
  updated around 2017 (https://apps.apple.com/us/app/id1176177802). No
  registration for it was found. It is the closest in kind, and dormant.
- EUIPO: its search is a script-only page that could not be read here; a
  web search found no BRICKWORKS EU trade mark.

A fuller knock-out screen on 2026-11-03 (USPTO's own search backend, EUIPO,
TMview, WIPO's Global Brand Database; the report, each register's queries
and raw results in bench/results/research/trademark-2026-11-03/) found the
same: no live BRICKWORKS mark for software or toys in the US, the EU or
Madrid. What it added:
- US reg. 7376310, BRICKWORK (singular), Brickwork India, class 42 IT and
  software-development consultancy, live: an examiner could cite it against
  BRICKWORKS for software services. A US filing would word its services
  narrowly (an online 3D design tool for toy building-brick models).
- Live software-services marks in this name in Chile and India, and Brickworks
  Ltd's class 42 marks in Australia and New Zealand, would contest a filing
  there.
- Unregistered users of the name for software: Brickworks Games (Cyprus,
  Grim Soul, over 25 million downloads) and the Mac viewer above, still on
  sale at $2.99. Neither has a registration.
- BRICKWORLD (the fan convention, class 41) and BRICKWAR (toy models) are the
  nearest marks for the same audience; neither is the name.
The decision stands: the name stays, nothing is filed now, and a filing, if
one is made, is narrow and US first. It is a screen, not counsel's
clearance.

None of these is software or toys in a live registration, and the ones
that are live sit in classes far from ours (9, 28, 42 for a CAD app). The
name stays. This is a search, not a clearance opinion: before anything
paid, a clearance search of the USPTO, EUIPO and WIPO records in classes
9, 28 and 42, and the old Mac app, by someone qualified.

**3. Minifigures stay in the app, never in our branding.** The app draws
them from the LDraw library, as Studio, LeoCAD and Mecabricks do, and has a
minifigure builder. The Minifigure is a LEGO Group mark [BR p.14], so it is
never a logo, a mascot, an icon of ours or the face of a page.

People's avatars are LEGO® minifigure figures (avatarkit, 2026-11-23; the
owner: "a brickworks avatar generator that is obviously lego minifig
themed"). The minifigure's shape is the LEGO Group's own, and "LEGO®" stays
an adjective: a LEGO® minifigure, never "a LEGO". Ours are drawn from
LDraw's parts (CC BY, credited in the maker and the footer), as a figure
built in the app is: the library's geometry through our own 3D, never a
copy of the LEGO Group's artwork. Each is a person's own and never
ours: no page, badge or mark of Brickworks is a minifigure, and Brickworks'
own account is shown as our mark (web/card.js HOUSE_HANDLE). Somebody who
makes none is shown one picked from the parts by their handle; anybody may
upload a picture instead.

**4. "Tower of Orthanc" becomes "Wizard's Tower".** Orthanc is a name from
The Lord of the Rings, and Rebrickable bars trademarked names from fan
models' names. Every public page, the pictures' alt text, the share card
and the gallery seed say Wizard's Tower, and so does the model's own title
(the first line of `models/orthanc.ldr`, which is what the app's bar, a
share link and the booklet show). Its figures were named for characters
from the same books, and are now the grey wizard, the white wizard and two
tower guards. The file keeps its name, which probes and tools open it by,
and so the app's list of examples still calls it Orthanc. Set numbers and
names stay where they are facts about the LEGO Group's sets ("10237 Tower
of Orthanc" in the designer's notes on colour).

**5. Printed parts stay.** They are the LDraw library's, under its
licences. The library is licensed CC BY 2.0 and CC BY 4.0 (1,488 of its
parts are still under both, by its CAreadme.txt), so the credit names both,
on every page's footer, in Help, About, on the booklet and in the README.

**6. Brickworks stays free.** The policy covers non-commercial use only
[FP] [BR p.9]. Any paid tier, ads, or selling parts lists or kits needs a
fresh review of all of the above first.

## Decision, 2026-10-30

**7. A set in the catalogue is shown by its own picture.** The owner, of
the site's library: "its not showing preview images of the actual sets, it
has those stupid images with a few parts in them". 27,000 of its 28,441 sets
were a collage of parts drawn by Brickworks, because rule 3 below kept every
picture our own. Every fan catalogue of sets (Rebrickable, Brickset,
BrickLink, Brick Owl, BrickEconomy) identifies a set by its picture, and a
person browsing for a set cannot find it among collages. So each set's card
and page in the library (`/library`, `/library/set/<number>`) show the set
as Rebrickable pictures it, where LDraw has no 3D model of it to render:
many are the LEGO Group's own box or catalogue photographs.

What keeps this inside the policy's spirit: the picture only identifies the
set it is beside, on that set's own catalogue entry, which is the use the
policy allows the mark itself ("to refer to LEGO products [...] which are
shown or discussed", [FP]); it is never our branding, our marketing, the
landing page, a share card of ours or an icon, which stay our own (rule 3);
Brickworks is free (Decision 6); each picture is credited to Rebrickable
where it is shown, as their terms ask; the files are kept on our own storage
(`tools/set_pictures.py`), so a visitor's browser never asks a third party;
and the takedown page (`/takedown`) takes any one down on request. Anything
that brings money in reopens this with the rest.

## Sources

Fetched on 2026-10-13. lego.com refuses scripts, so the policy's full text
was read from the Wayback Machine's copy of 2026-10-07 and its key sentences
checked against the live page.

- **[FP]** The Fair Play policy:
  https://www.lego.com/en-us/legal/notices-and-policies/fair-play
  (copy: https://web.archive.org/web/20261007061707/https://www.lego.com/en-us/legal/notices-and-policies/fair-play)
- **[BR]** The Fair Play brochure the policy links to, dated 01.11.18:
  https://www.lego.com/cdn/cs/legal/assets/blt1a4c9a959ce8e1cb/LEGO_Fairplay_Nov2018.pdf
- **[TOU]** lego.com terms of use, last modified 2026-02-27:
  https://www.lego.com/en-us/legal/terms-of-use. On trademarks it says only
  "see the LEGO Group Fair Play Policy".

## The rules we follow

**1. LEGO is an adjective, in capitals, with its ®.**

> If the LEGO trademark is used at all, it should always be used as an
> adjective, not as a noun. For example, say "MODELS BUILT OF LEGO BRICKS".
> Never say "MODELS BUILT OF LEGOs". [...] the trademark should appear in
> the same typeface as the surrounding text and should not be isolated or
> set apart [...] Finally, the LEGO trademark should always appear with a
> ® symbol each time it is used. [FP]

> ALWAYS write our trademarks in capital letters. ALWAYS use a noun after
> the trademark, e.g. LEGO® toys, LEGO values. NEVER add a possessive "s",
> plural "s" or hyphen, e.g. LEGO's design, more LEGOs to play with,
> LEGO-bricks. [BR p.7]

> the ® symbol is NOT used under any circumstances in company names such
> as e.g. the LEGO Group [BR p.7]

So: "LEGO® bricks", "a LEGO® set", "LEGO® Digital Designer". Never "Legos",
"LEGO's", "LEGO-compatible", or LEGO alone as a noun. When we mean the
company — "as LEGO made it" — we write "the LEGO Group", with no ®. In
plain-text files that may not be UTF-8 (the release README) the ® is "(R)".

**2. The disclaimer, word for word, wherever the mark is used.**

> A disclaimer should be used when the LEGO trademark appears on a Web
> page. An appropriate disclaimer would be "LEGO® is a trademark of the
> LEGO Group of companies which does not sponsor, authorize or endorse this
> site". However, a disclaimer will not serve to undo an improper trademark
> use. [FP]

> The disclaimer should include a reference to all LEGO trademarks that
> are included on the site. [BR p.10]

We use the [FP] sentence exactly. Only its last word changes, to say what
it is on: "site" on the web, "app" in the app and the README, "booklet" on
an instruction booklet. Where a page or the app names other LEGO marks, a
second sentence names them: "LEGO® Art, Technic, the Minifigure and the
Brick and Knob configurations are also trademarks of the LEGO Group."

**3. No LEGO logo, and none of the LEGO Group's own pictures.**

> We must, therefore, insist that the LEGO logo NEVER be used on an
> unofficial web site. [FP]

> The LEGO Group owns the copyrights to its building instructions,
> publications and to the photographs used in our catalogs and on our
> packages. [FP]

Every picture on the site and in the app is our own: screenshots of the app
and renders of LDraw models, made by the runs listed in
`web/img/manifest.json`. No box art, catalogue photos or official
instructions. The one exception is a set's own picture in the library's
catalogue, which identifies that set and nothing else (Decision 7). LDraw's own legal page lists "Rendered images generated from
the LDraw library" as not derivative of the parts
(https://www.ldraw.org/legal-info). The parts are credited, CC BY 2.0 and CC BY 4.0,
in the site's footers, the app's About, the booklet and the README.

**4. The mark is not in our names.** Not in the app's name, the domain, the
repository, a package, or a feature.

> The LEGO trademark should not be incorporated into an Internet
> address. [FP]

> This restriction applies to all registered LEGO trademarks, such as but
> not limited to; LEGO, MINDSTORMS®, DUPLO®, NINJAGO® and LEGOLAND®.
> [BR p.9]

The policy says nothing directly about feature names. We apply its reason —
nothing may suggest the LEGO Group made or endorses this — to them too.
The mosaic mode that lays a picture like a LEGO® Art set was called "LEGO
Art". It is now **Brick Art**, described as "in the style of LEGO® Art
sets". Sub-brands appear only as facts about the LEGO Group's sets ("the
rockets of LEGO® City sets"), never as the name of something of ours.

**5. Part names are descriptions.** "Technic brick", "Minifig torso" and the
like are the LDraw library's descriptions of the parts, and are how
BrickLink and Rebrickable name them too. We use them to say what a part
is, never as a brand of ours. That Technic is a LEGO Group mark ([BR p.3]
writes "Technic™") is why it is named in the second sentence of the
disclaimer.

**6. Licensed names are someone else's.** Set names in the catalogue data
include licensed marks ("LEGO Star Wars™ ... Harry Potter™, Disney™, DC
Comics™ Super Heroes and Jurassic World™", [BR p.4]). We use a set's name
only to say which set something comes from.

**7. Non-commercial use only.**

> The LEGO trademarks (but not the logo) may be used in a non-commercial
> manner to refer to LEGO products or elements which are shown or
> discussed on a web site, as long as the trademark is not unduly
> emphasized [...] [FP]

> The LEGO Group's trademarks and copyrighted material may NEVER be used by
> unrelated third parties for their own commercial or marketing purposes,
> unless formal permission or a written licence has been granted by the
> LEGO Group. [BR p.9]

Brickworks is free. If that changes, see "For counsel".

## Where the disclaimer is

| Where a person reads it | File |
|---|---|
| every page's footer: home, download, changelog, FAQ, privacy, 404 (with the second sentence) | `web/*.html` |
| the connector's sign-in page | `web/authorize.html` |
| the FAQ page's last answer, and its structured data | `web/faq.html` |
| the web app's loading page | `src/boot/shell.html` |
| a share page, and the page for a link that is gone | `api/share.js` (`NOTICE`) |
| Help, About Brickworks (with the second sentence) | `src/ui/shell.gd` (`_show_about`) |
| the foot of every instruction booklet page | `src/render/booklet_maker.gd` |
| the README (with the second sentence), and the README in each download | `README.md`, `tools/release.py` (`readme`) |

The embed card (`/m/<id>/embed`) is a small picture and a title inside
somebody else's page. It does not name the mark, and it links to the share
page, which carries the disclaimer.

## How it is held

`tests/test_trademarks.py` reads every file a person reads — the website,
the share page, the app's strings (not its comments or probes), the
connector's tool list, the README, the changelog and the release README —
and fails on:

- LEGO without its ®, or with a ® in "the LEGO Group";
- "Lego" or "Legos", any plural, any possessive;
- LEGO used as a noun for the company ("as LEGO made it");
- "laid in LEGO" with no noun after it;
- "LEGO CAD", which reads as a LEGO product;
- "LEGO Art" not followed by "set" or "sets": the line's name used as ours;
- and any place in the table above that has lost the disclaimer, word for
  word, or the second sentence where it belongs.

Each pattern is also run on a sentence it must catch, and a list of right
uses must get through all of them, so a pattern that never fires cannot
pass quietly. `tools/check.sh` runs it.

The designer is told the rule as well. Claude writes to the person in the
app's chat and in their own Claude, so the rules it designs by
(`Assistant._rules`) say: LEGO® in capitals, with its ®, as an adjective,
never plural or possessive, and the company is the LEGO Group.

Code comments, probes, internal names (`lego_name`, `print_lego`, the
feature map's ids) and the developer documents in `docs/` are not held to
this. The policy is about what the public reads.

## What comparable tools do

All fetched on 2026-10-13. None of them has LEGO in its name or domain.

| Tool | Its notice |
|---|---|
| LeoCAD, https://www.leocad.org/ | "LEGO® is a trademark of the LEGO Group of companies which does not sponsor, authorize or endorse this software." |
| Mecabricks, https://www.mecabricks.com/en/ | "LEGO®, the LEGO logo, the Minifigure, and the Brick and Knob configurations are trademarks of the LEGO Group of Companies which does not sponsor, authorize, or endorse this site." |
| LDraw.org, https://www.ldraw.org/legal-info | "LEGO® is a registered trademark of the LEGO Group, which does not sponsor, endorse, or authorize this site." |
| LDCad, https://www.melkert.net/LDCad (offline since 2026-12-20, "being moved"; as it was: https://arquivo.pt/wayback/20251215154931/http://www.melkert.net/LDCad) (Bricksmith the same) | "LEGO® is a registered trademark of the LEGO Group, which does not sponsor, endorse, or authorize this site." |
| Brickset, https://brickset.com/ | "LEGO, the LEGO logo, the Minifigure, and the Brick and Knob configurations are trademarks of the LEGO Group of Companies. ©2026 The LEGO Group." |
| Rebrickable, https://rebrickable.com/ | "LEGO® is a trademark of the LEGO Group of companies." |
| Brick Owl, https://www.brickowl.com/ | "LEGO, the LEGO logo are trademarks of The LEGO Group of companies which is not associated with Brick Owl" |
| BrickLink (the LEGO Group's own), https://www.bricklink.com/ | "LEGO, the LEGO logo, BrickLink, the Minifigure, DUPLO, [...] NINJAGO, VIDIYO and MINDSTORMS are trademarks of the LEGO Group. © 2026 The LEGO Group." |

Rebrickable's terms go further than the policy: "you must not use
trademarked terms in the MOC's name. For example, submitting a MOC named
"Tie Fighter" which is a term trademarked by Disney is not allowed"
(https://tostracker.app/document/rebrickablecom-tos, a copy of 2026-07-09;
rebrickable.com refused the fetch).

## For counsel

Questions the policy does not settle, and a person qualified to answer them
should. Listed most pressing first. Questions 1 to 4 and 6 were decided on
2026-10-13 (above) rather than left waiting; they stay here as they were
put, for whoever reviews them before anything paid.

1. **Our logo was a red brick with two knobs** (decided: redrawn, Decision 1). `web/icon.svg`, the
   favicons, the app icon (`assets/icon.png`) and the share card all draw
   it. The brochure names among the LEGO Group's trademarks "the LEGO logo,
   the minifigure, the basic brick and the knobs", adds that "even though
   they are not registered for construction toys, they are still
   registered for other toys and various other goods", and says of the
   marks it pictures: "They are not to be copied, depicted or used in any
   way without the prior consent of the LEGO Group" [BR p.8]. The policy:
   "In some countries, the LEGO Basic Brick is protected by a trademark
   registration" [FP]. In
   2019 the LEGO Group told the YouTuber behind Held der Steine "that he
   should stop using his logo, which features a stylised version of a LEGO
   brick" (https://www.brickfanatics.com/dispute-between-the-lego-group-and-vlogger-draws-media-attention/,
   2019-01-23). LEGO's own 2016 guidelines for user groups allowed bricks
   and knobs in a logo only to non-commercial groups, and told incorporated
   ones to drop them (https://www.eurobricks.com/forum/forums/topic/139417-mini-figs-on-lug-websites).
   This project's own earlier rule, in `docs/ATTRIBUTION.md` before this
   file replaced it, was "No stud-array pattern as a logo mark", and the
   icon has two. Is our mark safe, or should it be redrawn without knobs?
2. **The name Brickworks** (decided: kept, Decision 2). No clearance search has been done. There is a
   Mac App Store app called Brickworks, an LDraw model viewer by Matusalem
   Marques, last updated 2017 (https://apps.apple.com/us/app/id1176177802).
   Brickworks Limited is a large Australian maker of building materials. A
   knock-out search of the USPTO, EUIPO (with TMview) and WIPO records on
   2026-11-03 found no live BRICKWORKS mark for software or toys in classes
   9, 28 or 42; class 42 carries a moderate risk from BRICKWORK (US) and the
   Brickworks Ltd group (Australia, New Zealand) (docs/PLANS.md 8.5). It is
   a screen, not a clearance.
3. **Minifigure likeness** (decided: in the app, never our branding, Decision 3). The Minifigure is a LEGO Group trademark
   [BR p.14]. The app has a minifigure builder and draws minifigures from
   LDraw parts, and the site's pictures show them (the Orthanc's two
   wizards, the car's driver). Fan tools have done this for thirty years;
   none of it is in our branding. Is that enough?
4. **Real set numbers, set names and licensed names** (decided: the gallery model renamed, set numbers kept as facts, Decision 4). The designer's
   worked examples name the sets they come from ("As the LEGO Group built it
   in 10182 Cafe Corner"), including licensed sets ("75969 Hogwarts
   Astronomy Tower", "21309 NASA Apollo Saturn V"). The site's best picture
   is a Tower of Orthanc Claude designed, and the app ships it
   (`models/orthanc.ldr`): Orthanc is a name from The Lord of the Rings.
   Rebrickable bans trademarked names in fan models' names. Should the
   gallery model be renamed, and should the designer avoid licensed names
   in what it calls a model?
5. **The LEGO Group's own designs, rebuilt.** The worked constructions are
   sub-models of official sets from LDraw's model repository (CC BY 2.0,
   credited); the print editor starts from LDraw's copies of the LEGO
   Group's printed parts, licensed ones among them; colour names and element
   numbers are the LEGO Group's. LDraw's position covers renders of its
   library; it does not speak for the artwork on a printed part.
6. **Commercial use** (decided: free, and a fresh review before anything paid, Decision 6). Fair Play covers non-commercial use only [FP]
   [BR p.9]. Brickworks is free today. Anything paid — a subscription,
   ads, selling parts lists or kits — would need permission or advice.
7. **"Compatible with".** We never claim compatibility; we say the app is
   for LEGO® bricks. In New Zealand, ZURU's "LEGO Brick Compatible" packaging
   was held to infringe in 2023 because "ZURU was using the word to
   distinguish itself from competitors, rather than in a purely descriptive
   sense"
   (https://www.shortlandchambers.co.nz/news-articles/member-kevin-glover-wins-high-profile-trade-mark-case);
   reports say it was reversed on appeal in 2025, which was not confirmed.
   Is "a CAD app for LEGO® bricks" descriptive enough?
8. **The ® on every use.** [FP] asks for it "each time", which we do in
   everything a person reads. Whether the designer's replies in a person's
   own Claude must carry it too is beyond what we control; it is told to.
9. **The LEGO word on the studs of a render** (photoreal1, 2026-11-21;
   decided by the lead the same day, under the owner's 2026-10-13 rule that
   nothing waits on him). Allowed, in a render only. Best in the Product look
   draws the letters raised on every stud because the real parts carry them:
   a render shows a part the way a photograph of the part does, as Studio's
   Eyesight (the LEGO Group's own BrickLink), Mecabricks, LeoCAD's POV-Ray
   path and the LDraw library's logo studs have for decades. It is never our
   mark: rule 1 keeps the brick and its knobs out of our branding, the
   window's own look draws no letters, and nothing we make for ourselves
   (icons, cards, the site's chrome) shows them. A person's published render
   may, as a photograph of their model would. Anything that brings money in
   reopens it with the rest; RenderSettings can draw the moulding without the
   letters in one change if it must.
