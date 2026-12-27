"""Who modelled a model its sharer did not make, and its own licence
(gallery261, 2026-10-25): the gallery's shelf from the LDraw library.

supabase/modelled_by.sql adds shared_models.modelled_by, lets a model be
CC BY 2.0 (LDraw's CCAL 2.0) and defines again in full made_with.sql's
directory_card, so a key left out of the copy would be lost the day the
file is applied, with nothing failing. These hold the files together (the
copy keeps everything; the licences are the same ids in the SQL, the site
and the app's gallery tool; the credit line the app writes is the one the
server reads) and drive the real code: the server reads whom a file
credits, the card and the page say "Modelled by" them, and the licence
words credit them, never the account that shares it. What the SQL does is
proven by tools/modelled_by_try.sql in a rolled-back dry run, and that the
gallery answers as before by tools/sql_compare.mjs.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

SQL = (ROOT / "supabase/modelled_by.sql").read_text()
MADE_WITH = (ROOT / "supabase/made_with.sql").read_text()
DIRECTORY = (ROOT / "api/_directory.js").read_text()
STORE = (ROOT / "src/parts/model_store.gd").read_text()
LIBRARY = (ROOT / "src/net/model_library.gd").read_text()
TOOL = (ROOT / "src/net/gallery_tool.gd").read_text()
SHARED = (ROOT / "src/net/shared_models.gd").read_text()
LATER = (ROOT / "supabase/later.tsv").read_text()

def function(text: str, name: str) -> str:
    found = re.findall(rf"create or replace function public\.{name}\(.*?\$\$(.*?)\$\$", text, flags=re.S)
    assert found, f"no public.{name} in the file"
    return found[-1]


def squash(text: str) -> str:
    return re.sub(r"\s+", " ", re.sub(r"--[^\n]*", "", text)).strip()


def node(script: str) -> object | None:
    if shutil.which("node") is None:
        return None
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, check=True)
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_directory_card_is_made_with_sql_s_and_modelled_by() -> None:
    before = function(MADE_WITH, "directory_card")
    after = function(SQL, "directory_card")
    keys = re.findall(r"'([a-z_]+)', ", before)
    assert len(keys) >= 20
    for key in keys:
        assert f"'{key}', " in after, f"directory_card has lost {key}"
    assert squash(after).replace("'modelled_by', m.modelled_by, ", "") == squash(before)
    assert "made_with.sql\tdirectory_card\tmodelled_by.sql\t'modelled_by', m.modelled_by" in LATER


def test_the_licences_are_the_same_ids_in_the_sql_the_site_and_the_gallery_tool() -> None:
    check = re.search(r"check \(licence is null or licence in \(([^)]*)\)\)", SQL)
    assert check
    in_sql = sorted(re.findall(r"'([a-z0-9.-]+)'", check[1]))
    block = re.search(r"export const LICENCES = \{(.*?)\n\};", DIRECTORY, flags=re.S)[1]
    in_site = sorted(re.findall(r'^  "([a-z0-9.-]+)": \{', block, flags=re.M))
    # The gallery's tool says SharedModels' table, which a copy's credit reads too.
    assert "const LICENCES: Dictionary = SharedModels.LICENCES" in TOOL
    in_tool = sorted(re.findall(r'^\t"([a-z0-9.-]+)": \[', re.search(r"const LICENCES: Dictionary = \{(.*?)\n\}", SHARED,
                                                                  flags=re.S)[1], flags=re.M))
    assert in_sql == in_site == in_tool == ["all-rights-reserved", "cc-by-2.0", "cc-by-4.0", "cc-by-sa-4.0"]
    assert '"https://creativecommons.org/licenses/by/2.0/"' in DIRECTORY


def test_the_credit_line_the_app_writes_is_the_one_the_server_reads_its_page_from() -> None:
    assert 'const CREDIT_META := "0 !BRICKWORKS CREDIT "' in STORE
    assert "const FROM := \"LDraw's Official Model Repository\"" in LIBRARY
    assert "export const LDRAW_FROM = \"LDraw's Official Model Repository\";" in DIRECTORY
    assert "/^0 !BRICKWORKS CREDIT (\\{.*\\})[ \\t\\r]*$/m" in (ROOT / "api/_omr_credit.js").read_text()
    # The server never takes a name from the file: nothing in it reads "by".
    assert "said.by" not in (ROOT / "api/_omr_credit.js").read_text() and "modelledByIn" not in DIRECTORY


FIXTURE = ROOT / "tests/fixtures/omr_credit"


def credits(*texts: str) -> list | None:
    """What the server finds of who modelled each of [texts], as publishing
    asks it (api/_omr_credit.js libraryCredit), from a small copy of the
    app's Library (tests/fixtures/omr_credit: the index's entry for 346-2,
    another model of its page whose file is not there, and 6080-1) in place
    of the parts store, its parts counted by the real checkModel."""
    return node(
        "const { libraryCredit } = await import('./api/_omr_credit.js');"
        "const { checkModel } = await import('./api/share.js');"
        "const { readFileSync, existsSync } = await import('node:fs');"
        f"const root = {json.dumps(str(FIXTURE))};"
        "const index = async () => JSON.parse(readFileSync(root + '/library/index.json', 'utf8')).models;"
        "const file = async (entry) => existsSync(root + '/' + entry.file) ? readFileSync(root + '/' + entry.file, 'utf8') : null;"
        "const needsOf = (text) => checkModel(text).needs;"
        f"const texts = {json.dumps(list(texts))};"
        "const out = [];"
        "for (const text of texts) out.push(await libraryCredit(text, needsOf(text), { needsOf, index, file }));"
        "console.log(JSON.stringify(out));")


PUBLISHED = (FIXTURE / "346-2.published.ldr").read_text()
CREDIT_LINE = next(line for line in PUBLISHED.splitlines() if line.startswith("0 !BRICKWORKS CREDIT "))
PARTS = [n for n, line in enumerate(PUBLISHED.splitlines()) if line.startswith("1 ") and line.rstrip().endswith(".dat")]


def without(share: float) -> str:
    """The published 346-2 with every part line but [share] of them taken out."""
    lines = PUBLISHED.splitlines()
    cut = set(PARTS[: int(len(PARTS) * share)])
    return "\n".join(line for n, line in enumerate(lines) if n not in cut) + "\n"


def test_a_library_model_is_credited_from_the_library_not_from_its_file() -> None:
    # Its credit line names somebody famous: the name is the index's all the same.
    renamed = PUBLISHED.replace('"by":"Marc Giraudet"', '"by":"Somebody Famous"')
    said = credits(PUBLISHED, renamed)
    if said is None:
        return
    as_published, renamed_said = said
    # Which of the page's models it is, too (altbuilds: a set's own model is no alternate of it).
    assert as_published == {"name": "Marc Giraudet", "page": "https://library.ldraw.org/omr/sets/1024",
                            "licence": "cc-by-2.0", "changed": False, "set": "346-2", "alternate_of": None}
    assert renamed_said == as_published


def test_a_forged_credit_line_gets_nobody() -> None:
    own = "0 FILE my castle.ldr\n" + CREDIT_LINE + "\n0 My castle\n" \
        + "".join(f"1 4 {x * 20} 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n" for x in range(40))
    # The library model's own first FILE, and the credit line, over parts of its own.
    dressed = "0 FILE 346-2 - Main.ldr\n" + CREDIT_LINE + "\n0 Main\n" \
        + "".join(f"1 4 {x * 20} 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n" for x in range(40))
    elsewhere = PUBLISHED.replace("https://library.ldraw.org/omr/sets/1024", "https://library.ldraw.org/omr/sets/999999")
    no_line = PUBLISHED.replace(CREDIT_LINE + "\n", "")
    said = credits(own, dressed, elsewhere, no_line, without(0.6))
    if said is None:
        return
    assert said == [None, None, None, None, None], said


def test_a_changed_library_model_keeps_its_credit_and_says_it_was_changed() -> None:
    said = credits(without(0.1))
    if said is None:
        return
    assert said == [{"name": "Marc Giraudet", "page": "https://library.ldraw.org/omr/sets/1024",
                     "licence": "cc-by-2.0", "changed": True, "set": "346-2", "alternate_of": None}]


def test_the_card_says_who_modelled_it_not_who_shares_it() -> None:
    said = node(
        "const c = await import('./web/card.js');"
        "const base = { id: 'Abcde12345', name: 'LEGO® set 6080 King\\'s Castle', parts: 691, author: 'Brickworks',"
        "  by: { handle: 'brickworks', name: 'Brickworks' }, tags: [] };"
        "const credit = { name: 'Stefan Frenz', page: 'https://library.ldraw.org/omr/sets/1034' };"
        "console.log(JSON.stringify([c.cardHtml({ ...base, modelled_by: credit }), c.cardHtml(base),"
        "  c.cardHtml({ ...base, by: null, author: '', modelled_by: credit }),"
        "  c.cardHtml({ ...base, modelled_by: { ...credit, changed: true } }),"
        "  c.cardHtml({ ...base, modelled_by: credit }, { inWords: true })]));")
    if said is None:
        return
    modelled, shared, alone, changed, worded = said
    # The person who modelled it leads, as a sharer would, and who shares
    # it is said under it (sitebold): forty such cards read "Brickworks".
    assert ('<span class="who modeller" data-modelled-by title="Modelled by Stefan Frenz">'
            '<span class="avatar small c') in modelled and '<span>Stefan Frenz</span></span>' in modelled
    assert '<small class="via">Shared by Brickworks</small>' in modelled
    assert 'href="/u/brickworks"' not in modelled
    # With nobody sharing it (a set's card), words straight in the who-line,
    # which wrap on a narrow card, not a span that ends in "…" (at 390 px it
    # read "Modelled by Stefan Fr…").
    assert '<span class="who" data-modelled-by>Modelled by Stefan Frenz</span>' in alone and "via" not in alone
    # A model its sharer made: their profile, as before.
    assert 'href="/u/brickworks"' in shared and "Modelled by" not in shared
    # Changed by its sharer, it is theirs: their profile, and under it whose
    # model it was changed from. Stefan modelled LDraw's, not this one.
    assert 'href="/u/brickworks"' in changed and "Modelled by" not in changed
    assert '<small class="changed-from" data-changed-from>Changed from LDraw&#39;s model by Stefan Frenz</small>' in changed
    assert "data-changed-from" not in modelled and "data-changed-from" not in shared
    # On a set's own page (its Versions, web/set-page.js), LDraw's model as
    # it is says in words who modelled it, and nothing of who shares it
    # (sethub; the merge with sitebold's lead had dropped the words).
    assert '<span class="who" data-modelled-by>Modelled by Stefan Frenz</span>' in worded and "via" not in worded


def page_of(modelled_by: dict) -> dict | None:
    """The stand-in's watchtower page (Robin Castell's) as the real handler
    makes it, its row saying CC BY 2.0 and [modelled_by]."""
    return node(
        "const s = await import('./tools/web/design_stand_in.mjs');"
        "await s.serverPage('api', '/m/DesignAbc1');"
        "const real = globalThis.fetch;"
        "globalThis.fetch = async (input, init) => { const url = String(input.url || input);"
        "  const answer = await real(input, init);"
        "  if (!/rpc\\/directory_model$/.test(url)) return answer;"
        "  const page = await answer.json();"
        f"  return new Response(JSON.stringify({{ ...page, licence: 'cc-by-2.0', modelled_by: {json.dumps(modelled_by)} }}),"
        "    { status: 200, headers: { 'content-type': 'application/json' } }); };"
        "const r = await s.serverPage('api', '/m/DesignAbc1');"
        "console.log(JSON.stringify({ status: r.status, html: r.html }));")


def test_the_page_credits_who_modelled_it_with_its_ldraw_page_and_licence() -> None:
    page = page_of({"name": "Stefan Frenz", "page": "https://library.ldraw.org/omr/sets/1034"})
    if page is None:
        return
    assert page["status"] == 200
    html = page["html"]
    assert ('<p class="from modelled-by">Modelled by <b>Stefan Frenz</b> for '
            '<a href="https://library.ldraw.org/omr/sets/1034">LDraw&#39;s Official Model Repository</a></p>') in html
    # They head the page, by an avatar made from their name (a minifig since
    # avatarkit); who shares it is said under, with Follow.
    head = re.search(r'<div class="shared-by credit">.*?<span class="said"', html, flags=re.S)[0]
    assert head.startswith('<div class="shared-by credit"><span class="avatar ') and '</span><div class="names"><p class="from modelled-by">' in head
    assert re.search(r'<p class="shared-via"><span>Shared by <a class="who" href="/u/[a-z0-9-]+"><span class="avatar small[^"]*"[^>]*>.*?</span>'
                     r'<span>Robin Castell</span></a></span><button type="button" class="cta ghost small follow" data-follow="[a-z0-9-]+" hidden>', head)
    licence = re.search(r'<div class="licence">.*?</div>', html, flags=re.S)[0]
    assert "<b>CC BY 2.0.</b>" in licence
    assert ("credit Stefan Frenz, who modelled it for <a href=\"https://library.ldraw.org/omr/sets/1034\">"
            "LDraw&#39;s Official Model Repository</a> and link") in licence
    assert 'href="https://creativecommons.org/licenses/by/2.0/" rel="license"' in licence
    # Whoever shares it is not who to credit.
    assert "@design-tester" not in licence
    data = json.loads(re.search(r'<script type="application/ld\+json">(.*?)</script>', html, flags=re.S)[1])
    assert data["author"] == {"@type": "Person", "name": "Stefan Frenz", "url": "https://library.ldraw.org/omr/sets/1034"}
    # The way to it, a block of its own (seoaudit), is through the page that lists it: whoever shares it.
    blocks = [json.loads(one) for one in re.findall(r'<script type="application/ld\+json">(.*?)</script>', html, flags=re.S)]
    trail = next(one for one in blocks if one["@type"] == "BreadcrumbList")
    assert [one["name"] for one in trail["itemListElement"]] == ["Gallery", "Robin Castell", "Riverside Watchtower"]
    assert data["license"] == "https://creativecommons.org/licenses/by/2.0/"


def test_a_changed_one_s_page_says_who_changed_it() -> None:
    page = page_of({"name": "Stefan Frenz", "page": "https://library.ldraw.org/omr/sets/1034", "changed": True})
    if page is None:
        return
    html = page["html"]
    # Headed by whoever published it (designerRow), and under them whose
    # model it was changed from; never "Modelled by" for their version.
    assert ('<p class="from modelled-by" data-changed-from>Changed from LDraw\'s model by '
            '<a href="https://library.ldraw.org/omr/sets/1034">Stefan Frenz</a></p>') in html
    side = re.search(r'<div class="side">.*?<div class="actions">', html, flags=re.S)[0]
    assert "Modelled by" not in side and 'class="shared-by"' in side
    licence = re.search(r'<div class="licence">.*?</div>', html, flags=re.S)[0]
    assert "LDraw&#39;s Official Model Repository</a>, and say Robin Castell changed it and link" in licence


# A file of the Library's opened from the person's disk (filecredit, APP_UX15
# F7): the app holds it to its Library model by the server's rules
# (src/net/library_credit.gd) and writes the credit a Library open writes.
# 346-2.from_disk.ldr is what Share publishes of 346-2.mpd opened so, as the
# app writes it (filecredit_probe's published case checks it is, and
# --filecredit-write makes it).
FROM_DISK = (FIXTURE / "346-2.from_disk.ldr").read_text()
AS_LDRAW = (FIXTURE / "library/omr/346-2.mpd").read_text()
APP_CREDIT = (ROOT / "src/net/library_credit.gd").read_text()
OMR_CREDIT = (ROOT / "api/_omr_credit.js").read_text()


def test_the_app_holds_a_file_from_disk_to_the_server_s_own_rules() -> None:
    # The same least share and the same number of a page's models held to.
    assert "export const LEAST_SHARED = 0.5;" in OMR_CREDIT and "const LEAST_SHARED := 0.5" in APP_CREDIT
    assert "const MOST_CANDIDATES = 8;" in OMR_CREDIT and "const MOST_CANDIDATES := 8" in APP_CREDIT
    # The same name inside: the first FILE, else "0 Name:".
    assert "/^[ \\t]*0[ \\t]+FILE[ \\t]+(.+?)[ \\t\\r]*$/m" in OMR_CREDIT
    assert '"(?m)^[ \\\\t]*0[ \\\\t]+FILE[ \\\\t]+(.+?)[ \\\\t\\\\r]*$"' in APP_CREDIT
    assert "/^[ \\t]*0[ \\t]+Name:[ \\t]*(.+?)[ \\t\\r]*$/m" in OMR_CREDIT
    assert '"(?m)^[ \\\\t]*0[ \\\\t]+Name:[ \\\\t]*(.+?)[ \\\\t\\\\r]*$"' in APP_CREDIT
    # The licences it passes on, and a flexible part's pieces, as the publish counts them.
    assert re.search(r'SITE_LICENCE = \{ "CCAL 2\.0": "cc-by-2\.0", "CC BY 4\.0": "cc-by-4\.0" \}', OMR_CREDIT)
    assert 'const LICENCES: Array[String] = ["CCAL 2.0", "CC BY 4.0"]' in APP_CREDIT
    share = (ROOT / "api/share.js").read_text()
    in_server = dict(re.findall(r'\["([a-z0-9]+)", "([a-z_]+)"\]', re.search(r"FLEX_PIECES = new Map\(\[(.*?)\]\);",
                                                                          share, flags=re.S)[1]))
    in_app = dict(re.findall(r'"([a-z0-9]+)": "([a-z_]+)"', re.search(r"const FLEX_PIECES: Dictionary = \{(.*?)\}",
                                                                     APP_CREDIT, flags=re.S)[1]))
    assert in_server == in_app and len(in_app) == 11
    # The credit it writes is the Library open's (ModelLibrary.credit_of), and
    # a Library credit a file from disk says of itself is let go of first.
    main = (ROOT / "src/main.gd").read_text()
    body = re.search(r"func _credit_from_disk\(.*?\n(?=\n\n)", main, flags=re.S)[0]
    assert "into.credit = {}" in body and "into.credit = ModelLibrary.credit_of(entry)" in body
    assert "LibraryCredit.find(_model_library, text, file_name)" in body


def test_a_file_from_disk_that_matches_is_credited_as_a_library_open_is() -> None:
    # What Share publishes of it carries the credit line a Library open writes.
    line = next(one for one in FROM_DISK.splitlines() if one.startswith("0 !BRICKWORKS CREDIT "))
    said = json.loads(line[len("0 !BRICKWORKS CREDIT "):])
    assert said == {"by": "Marc Giraudet", "from": "LDraw's Official Model Repository", "licence": "CCAL 2.0",
                    "name": "346-2 House with Car", "page": "https://library.ldraw.org/omr/sets/1024"}
    # Everything else of the file is LDraw's, as it was, but the name it is
    # shared under, which a publish writes for any file it names otherwise.
    assert [one for one in FROM_DISK.splitlines() if one not in (line, "0 !BRICKWORKS TITLE 346-2")] \
        == AS_LDRAW.splitlines()
    credited = credits(FROM_DISK, PUBLISHED)
    if credited is None:
        return
    # The same as the Library's own open of it gets.
    assert credited[0] == credited[1] == {"name": "Marc Giraudet", "page": "https://library.ldraw.org/omr/sets/1024",
                                          "licence": "cc-by-2.0", "changed": False, "set": "346-2", "alternate_of": None}


def test_a_file_from_disk_that_does_not_match_gets_nothing() -> None:
    # The app writes no credit for a file it cannot match; the file as LDraw
    # has it, with none, is nobody's; and the line carried over onto a file
    # whose name inside is not the model's, or with too few of its parts, is
    # nobody's either.
    line = next(one for one in FROM_DISK.splitlines() if one.startswith("0 !BRICKWORKS CREDIT "))
    renamed = FROM_DISK.replace("0 FILE 346-2 - Main.ldr", "0 FILE my house.ldr", 1)
    parts = [n for n, one in enumerate(FROM_DISK.splitlines()) if one.startswith("1 ") and one.rstrip().endswith(".dat")]
    cut = set(parts[: int(len(parts) * 0.6)])
    thinned = "\n".join(one for n, one in enumerate(FROM_DISK.splitlines()) if n not in cut) + "\n"
    said = credits(AS_LDRAW, renamed, thinned)
    if said is None:
        return
    assert line in renamed and line in thinned
    assert said == [None, None, None], said


def test_a_credit_typed_into_a_file_from_disk_gets_nothing() -> None:
    # The app's own line, typed by hand: over bricks of its own; over the
    # model's own name inside and bricks of its own; naming another page over
    # the model itself.
    line = next(one for one in FROM_DISK.splitlines() if one.startswith("0 !BRICKWORKS CREDIT "))
    bricks = "".join(f"1 4 {x * 20} 0 0 1 0 0 0 1 0 0 0 1 3001.dat\n" for x in range(40))
    own = "0 FILE my house.ldr\n" + line + "\n0 My house\n" + bricks
    dressed = "0 FILE 346-2 - Main.ldr\n" + line + "\n0 Main\n" + bricks
    elsewhere = FROM_DISK.replace("https://library.ldraw.org/omr/sets/1024", "https://library.ldraw.org/omr/sets/1034")
    said = credits(own, dressed, elsewhere)
    if said is None:
        return
    assert said == [None, None, None], said
