"""The gallery's Builds tab (docs/SOCIAL.md section 7, item 8), held to what it promises.

Everybody's photos of real builds, newest first, a page of 24 at a time, each
linked to its model and its builder (api/_builds.js galleryBuilds,
/api/people?op=builds). A photo is there only while it may be shown anywhere
and nobody's report of it waits: never one hidden by the model's owner, taken
out, reported, of a model not listed or taken out, by an account taken out or
under 13, nor a test model's unless asked. Here the question asked of the
database and the page made of its rows, by the two pure functions the tab is
made of; tools/web/gallery_builds_flow.mjs drives it in a browser.
"""

from __future__ import annotations

import json
import re
import subprocess
from pathlib import Path
from urllib.parse import parse_qsl, unquote

ROOT = Path(__file__).resolve().parent.parent
PEOPLE = (ROOT / "api/people.js").read_text()
BUILDS_JS = (ROOT / "web/builds.js").read_text()
BUILDS_HTML = (ROOT / "web/builds.html").read_text()
CHECKS = (ROOT / "tools/release/preview_checks.sh").read_text()


def node(script: str):
    return json.loads(subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, check=True,
                                     capture_output=True, text=True).stdout)


# Storage's list-v2 as Supabase answers it (bench/results/dbload-2026-12-22
# listv2_prefix.out): the names that start with the prefix, case and all, a
# page of [limit] after the cursor, and the cursor of the next. Every ask is
# kept in listsAsked, so a test can say what was listed and how.
LIST_V2 = r"""
const listsAsked = [];
const listV2 = (bucket, files, init) => {
  const asked = JSON.parse(init.body);
  listsAsked.push({ bucket, ...asked });
  const { prefix = "", limit = 100, cursor } = asked;
  const after = cursor ? Buffer.from(cursor, "base64").toString() : "";
  const matching = files.filter((f) => f.name.startsWith(prefix) && f.name > after)
    .sort((a, b) => (a.name < b.name ? -1 : 1));
  const page = matching.slice(0, limit);
  const hasNext = matching.length > limit;
  return new Response(JSON.stringify({ hasNext, folders: [], objects: page,
    ...(hasNext ? { nextCursor: Buffer.from(page.at(-1).name).toString("base64") } : {}) }), { status: 200 });
};
"""


def query(**options) -> tuple[str, dict]:
    path = node(f"""
import {{ buildsQuery }} from "./api/_builds.js";
console.log(JSON.stringify(buildsQuery({json.dumps(options)})));
""")
    table, _, rest = path.partition("?")
    asked: dict[str, list[str]] = {}
    for key, value in parse_qsl(rest, keep_blank_values=True):
        asked.setdefault(key, []).append(unquote(value))
    return table, asked


BARRED = "00000000-0000-4000-8000-0000000000a1"


def test_it_asks_only_what_may_be_shown() -> None:
    table, asked = query(page=1, tests=False, barred=[BARRED], waiting=["PhotoRep01"])
    assert table == "build_photos"
    # Not hidden by the model's owner, not taken out, nobody's report waiting.
    assert asked["hidden_at"] == ["is.null"] and asked["removed_at"] == ["is.null"]
    assert asked["id"] == ["not.in.(PhotoRep01)"]
    # Its model listed, published, not taken out, not a test model, its
    # designer and its builder not taken out.
    for key, value in (("shared_models.published", "is.true"), ("shared_models.listed", "is.true"),
                       ("shared_models.barred", "is.false"), ("shared_models.test", "is.false"),
                       ("shared_models.owner", f"not.in.({BARRED})"), ("account", f"not.in.({BARRED})")):
        assert asked[key] == [value], key
    assert "shared_models!inner(" in asked["select"][0]


def test_newest_first_a_page_of_24_and_one_more_to_know() -> None:
    _, first = query(page=1, tests=False, barred=[], waiting=[])
    _, third = query(page=3, tests=True, barred=[], waiting=[])
    assert first["order"] == ["at.desc,id.desc"]
    assert first["limit"] == ["25"] and first["offset"] == ["0"]
    assert third["limit"] == ["25"] and third["offset"] == ["48"]
    # A probe's own (tests) asks test models too; nobody barred, nothing waiting: no empty lists.
    assert "shared_models.test" not in third and "id" not in third and "account" not in third


def test_a_search_asks_for_every_word_in_the_model_built() -> None:
    # The gallery's one search box asks the Builds tab too (web/gallery.js):
    # every word in the model's name, whatever its case, and nothing else of
    # what was typed.
    _, asked = query(page=1, tests=False, barred=[], waiting=[], q="Red  castle, (tower)*")
    assert asked["shared_models.name"] == ["ilike.*Red*", "ilike.*castle*", "ilike.*tower*"]
    _, unasked = query(page=1, tests=False, barred=[], waiting=[], q="  ")
    assert "shared_models.name" not in unasked


def page(rows: list, **options) -> dict:
    return node(f"""
import {{ buildsPage }} from "./api/_builds.js";
console.log(JSON.stringify(buildsPage({json.dumps(rows)}, {json.dumps(options)})));
""")


def row(n: int, account: str = "a1", words=None) -> dict:
    return {"id": f"Photo{n:05}", "model": f"Model{n:05}", "account": account, "words": words, "width": 1200,
            "height": 900, "at": f"2026-10-{30 - n % 28:02}T12:00:00Z",
            "shared_models": {"name": f"Tower <{n}>", "owner": "o1"}}


def test_each_photo_says_its_model_and_its_builder() -> None:
    said = page([row(1, "a1", "  It   stands. "), row(2, "a2")], origin="https://x.test",
                people={"a1": {"handle": "jo-builds", "name": "Jo"}}, unshown=[])
    first, second = said["photos"]
    assert first == {"id": "Photo00001", "model": "Model00001", "model_name": "Tower <1>", "words": "It stands.",
                     "width": 1200, "height": 900, "at": "2026-10-29T12:00:00Z",
                     "by": {"handle": "jo-builds", "name": "Jo"},
                     "url": "https://x.test/api/people?op=photo_file&id=Photo00001",
                     "card": "https://x.test/api/people?op=photo_file&id=Photo00001&size=card",
                     "page": "https://x.test/m/Model00001#photo-Photo00001"}
    # A builder with no profile is nobody's link.
    assert second["by"] is None and second["words"] is None
    assert said["more"] is False


def test_a_builder_not_shown_in_public_is_left_out() -> None:
    said = page([row(1, "a1"), row(2, "young"), row(3, "a1")], origin="", people={}, unshown=["young"])
    assert [one["id"] for one in said["photos"]] == ["Photo00001", "Photo00003"]


def test_the_25th_row_says_there_is_more_and_is_not_shown() -> None:
    said = page([row(n) for n in range(1, 26)], origin="", people={}, unshown=[])
    assert len(said["photos"]) == 24 and said["more"] is True
    assert page([row(n) for n in range(1, 25)], origin="", people={}, unshown=[])["more"] is False


def test_the_tab_asks_the_api_and_says_none_in_its_own_words() -> None:
    assert 'op === "builds"' in PEOPLE and "galleryBuilds(" in PEOPLE
    assert "op=builds" in BUILDS_JS and "buildCard(" in BUILDS_JS
    empty = BUILDS_HTML[BUILDS_HTML.index('id="builds-empty"'):]
    empty = empty[:empty.index("</div>")]
    assert "I built it" in empty and 'href="/gallery"' in empty


def test_it_is_a_tab_of_the_gallery_beside_top_new_and_collections() -> None:
    # Marked on its own page; a tab on the gallery's and the LDraw library's.
    tabs = BUILDS_HTML[BUILDS_HTML.index('<nav class="tabs"'):]
    tabs = tabs[:tabs.index("</nav>")]
    assert '<a href="/builds" data-tab="builds" data-press="gallery_tab_builds" aria-current="page">Builds</a>' in tabs
    for page in ("gallery.html", "library.html"):
        html = (ROOT / "web" / page).read_text()
        tabs = html[html.index('<nav class="tabs"'):]
        tabs = tabs[:tabs.index("</nav>")]
        links = re.findall(r'<a href="([^"]+)"', tabs)
        assert "/builds" in links, page
        assert links.index("/builds") == links.index("/gallery-lists") - 1, page


def card(photo: dict) -> str:
    return subprocess.run(["node", "--input-type=module", "-e", f"""
import {{ buildCardHtml }} from "./web/card.js";
console.log(buildCardHtml({json.dumps(photo)}));
"""], cwd=ROOT, check=True, capture_output=True, text=True).stdout


def test_a_card_links_its_model_and_builder_and_says_every_word_as_text() -> None:
    drawn = card({"id": "PhotoAbc01", "model": "ModelAbc01", "model_name": "Keep <b>", "words": 'Took "a day" <script>',
                  "at": "2026-10-30T10:00:00Z", "width": 1200, "height": 900,
                  "by": {"handle": "kim-builds", "name": "Kim & Co"}})
    assert '<article class="model build-card" data-id="PhotoAbc01" data-model="ModelAbc01">' in drawn
    assert 'href="/m/ModelAbc01#photo-PhotoAbc01"' in drawn
    # The photo's copy at most 480 px wide, not the whole kept photo.
    assert 'src="/api/people?op=photo_file&amp;id=PhotoAbc01&amp;size=card"' in drawn
    assert 'href="/u/kim-builds"' in drawn and "Built by Kim &amp; Co" in drawn
    assert "Keep &lt;b&gt;" in drawn and "&lt;script&gt;" in drawn and "<script>" not in drawn and "<b>Keep" not in drawn
    assert 'alt="A build of Keep &lt;b&gt; by Kim &amp; Co"' in drawn
    assert '<time class="when" datetime="2026-10-30T10:00:00.000Z">30 Oct 2026</time>' in drawn


def test_a_builder_with_no_profile_shown_is_named_by_no_link() -> None:
    for by in (None, {"handle": "../evil", "name": "X"}):
        drawn = card({"id": "PhotoAbc02", "model": "ModelAbc01", "model_name": "Keep", "by": by})
        assert "/u/" not in drawn and "Built by a builder" in drawn


def test_its_flow_is_a_preview_check() -> None:
    assert "gallery_builds_flow.mjs" in CHECKS


def test_a_card_loads_a_copy_that_fills_its_card() -> None:
    # The Builds tab's cards loaded the whole kept photo, up to 1,600 px, for
    # a card a quarter of a laptop's width (socialtails). Each photo is kept
    # with a copy just large enough to cover a 4:3 card at 480 px, its shape
    # kept, never made larger: a copy bounded by its width alone was short of
    # pixels in a 4:3 card for a wide photo (streview, 1.5 to 1.74 times).
    got = node("""
import { encode } from "./api/_jpeg.js";
import { cardPhoto, cleanPhoto, decodePicture } from "./api/_photo.js";
import { buildCardHtml, cardSize, photoSrc } from "./web/card.js";
const photo = (width, height) => {
  const data = Buffer.alloc(width * height * 4, 200);
  return Buffer.from(encode({ width, height, data }, 85).data);
};
const out = {};
for (const [name, w, h] of [["landscape", 4000, 3000], ["wide", 4000, 2100], ["portrait", 1200, 1600], ["small", 300, 200]]) {
  const kept = await cleanPhoto(photo(w, h), "image/jpeg");
  const card = await decodePicture(kept.card.bytes, "image/jpeg");
  const again = await cardPhoto(kept.bytes);
  const size = cardSize(kept.width, kept.height);
  out[name] = { kept: [kept.width, kept.height], card: [card.width, card.height], said: [kept.card.width, kept.card.height],
    again: [again.width, again.height], size: [size.width, size.height], smaller: kept.card.bytes.length <= kept.bytes.length };
}
out.src = [photoSrc("PhotoAaa01"), photoSrc("PhotoAaa01", { card: true })];
out.html = /<img src="([^"]+)"/.exec(buildCardHtml({ id: "PhotoAaa01", model: "ModelAaa01", model_name: "A keep", width: 1600, height: 1200 }))[1];
out.none = cardSize(0, 900);
console.log(JSON.stringify(out));
""")
    assert got["landscape"] == {"kept": [1600, 1200], "card": [480, 360], "said": [480, 360], "again": [480, 360],
                                "size": [480, 360], "smaller": True}
    # Wide: 360 high, so a 4:3 card's 480 by 360 is filled.
    assert got["wide"]["kept"] == [1600, 840] and got["wide"]["card"] == [686, 360] == got["wide"]["size"]
    assert got["wide"]["again"] == [686, 360]
    assert got["portrait"]["kept"] == [1200, 1600] and got["portrait"]["card"] == [480, 640] == got["portrait"]["size"]
    assert got["small"]["kept"] == [300, 200] and got["small"]["card"] == [300, 200] and got["small"]["again"] == [300, 200]
    assert got["src"] == ["/api/people?op=photo_file&id=PhotoAaa01", "/api/people?op=photo_file&id=PhotoAaa01&size=card"]
    assert got["html"] == "/api/people?op=photo_file&amp;id=PhotoAaa01&amp;size=card"
    assert got["none"] == {"width": 0, "height": 0}


def test_every_place_a_photo_is_drawn_offers_the_copy_and_the_whole() -> None:
    # The copy was drawn at a whole column's width on a profile and 260 by
    # 190 on a model's page, 1.5 to 2.26 times its size (streview), and the
    # feed, Latest and Designs drew the whole photo where the copy would do.
    # Every place now gives the browser both, each described by its width
    # once cut to the place's shape, and how wide the place draws it.
    got = node("""
import { PHOTO_PLACES, photoAttrs, photoPicture } from "./web/card.js";
const wide = { id: "PhotoAaa01", width: 1600, height: 840 };
const out = {};
for (const place of Object.keys(PHOTO_PLACES)) out[place] = photoPicture(wide, place);
out.square = photoPicture({ id: "PhotoAaa01", width: 1080, height: 1080 }, "card");
out.small = photoPicture({ id: "PhotoAaa01", width: 300, height: 200 }, "card");
out.sizeless = photoPicture({ id: "PhotoAaa01" }, "columns");
out.attrs = photoAttrs(wide, "card");
out.eager = photoPicture(wide, "card", { lazy: false }).sizes;
console.log(JSON.stringify(out));
""")
    card, whole = "/api/people?op=photo_file&id=PhotoAaa01&size=card", "/api/people?op=photo_file&id=PhotoAaa01"
    # A 4:3 card cuts the 686 by 360 copy to 480 across, the whole to 1120.
    assert got["card"] == {"src": card, "srcset": f"{card} 480w, {whole} 1120w",
                           "sizes": "auto, (min-width: 900px) min(25vw, 382px), (min-width: 600px) 34vw, 50vw",
                           "card": "686x360", "whole": whole}
    assert got["thumb"]["srcset"] == f"{card} 480w, {whole} 1120w" and got["thumb"]["sizes"] == "auto, 96px"
    assert got["strip"]["srcset"] == f"{card} 432w, {whole} 1008w"
    assert got["builders"]["srcset"] == f"{card} 480w, {whole} 1120w"
    # Drawn whole, in columns and in the feed: each its own width.
    assert got["columns"]["srcset"] == f"{card} 686w, {whole} 1600w"
    assert got["feed"]["srcset"] == f"{card} 686w, {whole} 1600w" and got["feed"]["sizes"] == "auto, min(600px, 100vw)"
    assert got["square"]["srcset"] == f"{card} 480w, {whole} 1080w" and got["square"]["card"] == "480x480"
    # No larger than its copy: the copy alone. Of no size: the whole alone.
    assert got["small"] == {"src": card, "srcset": "", "sizes": "", "card": "", "whole": ""}
    assert got["sizeless"]["src"] == whole and got["sizeless"]["srcset"] == ""
    # Chrome reads an eager picture's "auto" as the whole window: none there.
    assert got["eager"] == "(min-width: 900px) min(25vw, 382px), (min-width: 600px) 34vw, 50vw"
    assert got["attrs"].startswith('src="/api/people?op=photo_file&amp;id=PhotoAaa01&amp;size=card" srcset="')
    assert 'data-card="686x360" data-whole="/api/people?op=photo_file&amp;id=PhotoAaa01"' in got["attrs"]
    # Every place draws through it: no page asks for the copy alone, nor
    # draws the whole photo from an answer's url.
    drawn = {"web/card.js": 'photoAttrs(photo, "card", { lazy: !eager })', "api/people.js": 'photoAttrs(one, "columns")',
             "api/share.js": 'photoAttrs(photo, "strip")', "web/profile.js": 'setPhoto(img, photo, "columns")',
             "web/model-page.js": 'setPhoto(img, photo, "strip")', "web/designs.js": 'setPhoto(picture, one, "builders")',
             "web/feed.js": 'setPhoto(img, one.photo, "feed")'}
    for name, call in drawn.items():
        assert call in (ROOT / name).read_text(), name
    assert 'photoAttrs(photo, "thumb", { lazy })' in (ROOT / "api/share.js").read_text()
    assert 'setPhoto(small, photo, "thumb")' in (ROOT / "web/model-page.js").read_text()
    assert 'setPhoto(img, one, "columns")' in (ROOT / "web/feed.js").read_text()
    for name in ("web/feed.js", "web/profile.js", "web/model-page.js", "web/designs.js", "web/builds.js", "api/people.js", "api/share.js"):
        text = (ROOT / name).read_text()
        assert "{ card: true }" not in text and ".photo.url" not in text and "here(one.url" not in text, name
    # Chrome takes the smaller of two pictures until the screen passes their
    # geometric mean, so each page watches its photos and gives the whole
    # where the copy would be drawn larger (sharpPhotos).
    for name in ("web/builds.js", "web/profile.js", "web/model-page.js", "web/designs.js", "web/feed.js", "web/photos.js"):
        assert "sharpPhotos(" in (ROOT / name).read_text(), name
    assert '<script src="/photos.js" type="module"></script>' in PEOPLE and 'photos: tab === "builds"' in PEOPLE


def test_each_answer_says_where_the_copy_is_too() -> None:
    for name in ("api/_follows.js", "api/_designers.js", "api/_builds.js", "api/people.js"):
        text = (ROOT / name).read_text()
        assert "photoUrls(origin," in text and "/api/people?op=photo_file&id=${" not in text, name


def test_a_copy_is_made_once_and_never_outlives_its_photo() -> None:
    # A photo kept before there were copies has one made the first time a
    # card asks, kept beside it; so has one whose copy is not the size the
    # pages describe it by (one made before copies covered a 4:3 card). Made
    # while the photo is taken out, or while its account's files are deleted
    # (api/account.js deletes them by name, then the rows), the copy goes
    # too: a red run's copies outlived their accounts so (socialtails,
    # 2026-11-06). A delete that fails is said in the log, for the sweep.
    got = node(r"""
process.env.SUPABASE_URL = "http://project.test";
process.env.SUPABASE_SECRET_KEY = "k";
import { encode } from "./api/_jpeg.js";
import { decodePicture } from "./api/_photo.js";
const files = new Map();
const row = { id: "PhotoAaa01", model: "ModelAaa01", account: "a", width: 1600, height: 840, removed_at: null, hidden_at: null };
let onPut = () => {};
let deleting = true;
const logged = [];
console.error = (...words) => logged.push(words.join(" "));
globalThis.fetch = async (url, init = {}) => {
  const where = new URL(url);
  const method = init.method || "GET";
  if (where.pathname.startsWith("/rest/v1/build_photos")) return new Response(JSON.stringify(row.gone ? [] : [row]), { status: 200 });
  if (where.pathname.startsWith("/rest/v1/shared_models")) return new Response(JSON.stringify([{ id: row.model }]), { status: 200 });
  const object = /^\/storage\/v1\/object\/build-photos\/(.+)$/.exec(where.pathname);
  if (object && method === "POST") { files.set(object[1], Buffer.from(init.body)); onPut(object[1]); return new Response("{}", { status: 200 }); }
  if (object) return files.has(object[1]) ? new Response(method === "HEAD" ? null : files.get(object[1]), { status: 200 }) : new Response("{}", { status: 400 });
  if (where.pathname === "/storage/v1/object/build-photos" && method === "DELETE") {
    if (!deleting) return new Response("{}", { status: 503 });
    for (const name of JSON.parse(init.body).prefixes) files.delete(name);
    return new Response("[]", { status: 200 });
  }
  return new Response("{}", { status: 404 });
};
const { photoFile } = await import("./api/_builds.js");
const jpeg = (width, height) => Buffer.from(encode({ width, height, data: Buffer.alloc(width * height * 4, 120) }, 85).data);
const whole = jpeg(1600, 840);
const size = async (bytes) => { const one = await decodePicture(bytes, "image/jpeg"); return [one.width, one.height]; };
const shown = async () => true;
const out = {};
files.set("PhotoAaa01.jpg", whole);
const first = await photoFile("PhotoAaa01", shown, { card: true });
out.made = [await size(first), [...files.keys()].sort()];
const again = await photoFile("PhotoAaa01", shown, { card: true });
out.kept = Buffer.compare(again, first) === 0;
// A copy kept under the old rule, 480 wide whatever its height: made again.
files.set("PhotoAaa01.card.jpg", jpeg(480, 252));
const remade = await photoFile("PhotoAaa01", shown, { card: true });
out.remade = [await size(remade), await size(files.get("PhotoAaa01.card.jpg"))];
// Its account deleted as the copy is made: the files by name, then the row.
files.clear(); files.set("PhotoAaa01.jpg", whole);
onPut = (name) => { if (name.endsWith(".card.jpg")) { files.delete("PhotoAaa01.jpg"); files.delete("PhotoAaa01.card.jpg"); files.set(name, Buffer.from("late")); } };
out.deleted = [await photoFile("PhotoAaa01", shown, { card: true }), [...files.keys()]];
// Taken out as the copy is made.
files.clear(); files.set("PhotoAaa01.jpg", whole);
onPut = (name) => { if (name.endsWith(".card.jpg")) row.removed_at = "2026-11-06T00:00:00Z"; };
out.taken = [await photoFile("PhotoAaa01", shown, { card: true }), [...files.keys()]];
// And storage refusing the copy's delete: said, not swallowed.
files.clear(); files.set("PhotoAaa01.jpg", whole); row.removed_at = null; deleting = false;
out.refused = [await photoFile("PhotoAaa01", shown, { card: true }), [...files.keys()].sort(), logged];
console.log(JSON.stringify(out));
""")
    assert got["made"] == [[686, 360], ["PhotoAaa01.card.jpg", "PhotoAaa01.jpg"]]
    assert got["kept"] is True
    assert got["remade"] == [[686, 360], [686, 360]]
    assert got["deleted"] == [None, []]
    assert got["taken"] == [None, ["PhotoAaa01.jpg"]]
    assert got["refused"][0] is None and got["refused"][1] == ["PhotoAaa01.card.jpg", "PhotoAaa01.jpg"]
    assert any("the card copy of PhotoAaa01 outlived its photo and was not deleted" in line and "503" in line
               for line in got["refused"][2]), got["refused"][2]


def test_the_sweep_deletes_a_photos_files_once_it_is_gone() -> None:
    # A copy could outlive its photo: a cleanup's failure was swallowed, a
    # rollback or another deployment deleted only <id>.jpg, and the daily
    # sweep never looked at build-photos (streview). It now deletes every
    # file of a photo with no row or taken out, over an hour old, says a
    # failure, and leaves everything else.
    got = node(LIST_V2 + r"""
process.env.SUPABASE_URL = "http://project.test";
process.env.SUPABASE_SECRET_KEY = "k";
process.env.SUPABASE_PUBLISHABLE_KEY = "p";
process.env.CRON_SECRET = "cron";
const now = Date.now();
const old = new Date(now - 2 * 3600 * 1000).toISOString();
const young = new Date(now - 10 * 60 * 1000).toISOString();
const listed = (name, at) => ({ name, id: name, updated_at: at });
let photos = [listed("LiveAaaa01.jpg", old), listed("LiveAaaa01.card.jpg", old), listed("GoneAaaa02.card.jpg", old),
  listed("TakeAaaa03.jpg", old), listed("TakeAaaa03.card.jpg", old), listed("YoungAaa04.card.jpg", young),
  listed("notes.txt", old), listed("HideAaaa05.jpg", old)];
const rows = [{ id: "LiveAaaa01", removed_at: null }, { id: "TakeAaaa03", removed_at: "2026-11-01T00:00:00Z" },
  { id: "HideAaaa05", removed_at: null }];
let deleting = true;
const deleted = [];
const logged = [];
console.error = (...words) => logged.push(words.join(" "));
globalThis.fetch = async (url, init = {}) => {
  const where = new URL(url);
  const method = init.method || "GET";
  if (where.pathname === "/storage/v1/object/list-v2/build-photos") return listV2("build-photos", photos, init);
  if (where.pathname.startsWith("/storage/v1/object/list-v2/")) return listV2("", [], init);
  if (where.pathname === "/storage/v1/object/build-photos" && method === "DELETE") {
    if (!deleting) return new Response("{}", { status: 503 });
    deleted.push(...JSON.parse(init.body).prefixes);
    return new Response("[]", { status: 200 });
  }
  if (where.pathname === "/rest/v1/build_photos") {
    const ids = /^in\.\((.*)\)$/.exec(where.searchParams.get("id"))[1].split(",");
    return new Response(JSON.stringify(rows.filter((row) => ids.includes(row.id))), { status: 200 });
  }
  if (method === "DELETE") return new Response(null, { status: 204 });
  return new Response("[]", { status: 200 });
};
const { photosGone } = await import("./api/_builds.js");
const share = (await import("./api/share.js")).default;
const sweep = async (query) => {
  const response = { statusCode: 200, body: "", setHeader() { return this; }, status(code) { this.statusCode = code; return this; },
    json(value) { this.body = value; return this; }, end() { return this; } };
  await share({ method: "GET", query: { op: "sweep", ...query }, headers: { authorization: "Bearer cron" } }, response);
  return [response.statusCode, response.body.photos];
};
const out = {};
out.pure = photosGone([{ name: "AaaaAaaa01.jpg", at: old }, { name: "BbbbBbbb02.card.jpg", at: young }], [], { now, age: 3600000 });
out.daily = await sweep({});
out.deleted = deleted.splice(0);
// One photo asked by name: its files whatever their age, nothing else.
out.one = await sweep({ only: "NoModel001", photos: "YoungAaa04" });
out.oneDeleted = deleted.splice(0);
// A model asked alone: no photo looked at.
out.models = await sweep({ only: "NoModel001" });
// Storage refusing: said in the log and the answer, the sweep answered.
deleting = false;
out.refused = await sweep({});
out.logged = logged;
console.log(JSON.stringify(out));
""")
    assert got["pure"] == ["AaaaAaaa01.jpg"]
    status, said = got["daily"]
    assert status == 200 and said["looked_at"] == 7
    # No row, or taken out: gone. Live, hidden, young, or no photo's name: kept.
    assert sorted(said["removed"]) == ["GoneAaaa02.card.jpg", "TakeAaaa03.card.jpg", "TakeAaaa03.jpg"]
    assert sorted(got["deleted"]) == sorted(said["removed"])
    assert got["one"] == [200, {"looked_at": 1, "removed": ["YoungAaa04.card.jpg"]}]
    assert got["oneDeleted"] == ["YoungAaa04.card.jpg"]
    assert got["models"] == [200, None]
    assert got["refused"][0] == 200 and "503" in got["refused"][1]["trouble"]
    assert any(line.startswith("sweep: build photos:") and "503" in line for line in got["logged"]), got["logged"]



SWEEP_HARNESS = LIST_V2 + r"""
process.env.SUPABASE_URL = "http://project.test";
process.env.SUPABASE_SECRET_KEY = "k";
process.env.SUPABASE_PUBLISHABLE_KEY = "p";
process.env.CRON_SECRET = "cron";
const old = new Date(Date.now() - 2 * 3600 * 1000).toISOString();
const ids = (kind) => Array.from({ length: 12 }, (_, n) => `${kind}${String(n + 1).padStart(5, "0")}`);
const models = ids("Model"), photos = ids("Photo");
const listed = (name) => ({ name, id: name, updated_at: old });
let modelFiles = models.flatMap((id) => [listed(`${id}.mpd`), listed(`${id}.png`)]);
const photoFiles = photos.flatMap((id) => [listed(`${id}.jpg`), listed(`${id}.card.jpg`)]);
// What the rows' reads answer: every row but these, or (null) nothing at all,
// 200 and empty, as a wrong key under RLS answers.
let missing = null;
// The links whose rows were deleted (supabase/models_gone.sql).
let goneLinks = [];
const deleted = { "shared-models": [], "build-photos": [] };
const logged = [];
console.error = (...words) => logged.push(words.join(" "));
const asked = (where) => /^in\.\((.*)\)$/.exec(where.searchParams.get("id"))[1].split(",");
const rowsOf = (where) => (missing === null ? [] : asked(where).filter((id) => !missing.includes(id)));
globalThis.fetch = async (url, init = {}) => {
  const where = new URL(url);
  const method = init.method || "GET";
  if (where.pathname === "/storage/v1/object/list-v2/shared-models") return listV2("shared-models", modelFiles, init);
  if (where.pathname === "/storage/v1/object/list-v2/build-photos") return listV2("build-photos", photoFiles, init);
  if (where.pathname.startsWith("/storage/v1/object/list-v2/")) {
    return listV2(where.pathname.replace("/storage/v1/object/list-v2/", ""), [], init);
  }
  const bucket = where.pathname.replace("/storage/v1/object/", "");
  if (method === "DELETE" && bucket in deleted) {
    deleted[bucket].push(...JSON.parse(init.body).prefixes);
    return new Response("[]", { status: 200 });
  }
  if (where.pathname === "/rest/v1/shared_models_gone" && method === "GET") {
    return new Response(JSON.stringify(asked(where).filter((id) => goneLinks.includes(id)).map((id) => ({ id }))), { status: 200 });
  }
  if (where.pathname === "/rest/v1/shared_models") return new Response(JSON.stringify(rowsOf(where).map((id) => ({ id }))), { status: 200 });
  if (where.pathname === "/rest/v1/build_photos") {
    return new Response(JSON.stringify(rowsOf(where).map((id) => ({ id, removed_at: null }))), { status: 200 });
  }
  if (method === "DELETE") return new Response(null, { status: 204 });
  return new Response("[]", { status: 200 });
};
const share = (await import("./api/share.js")).default;
const sweep = async (query) => {
  const response = { statusCode: 200, body: "", setHeader() { return this; }, status(code) { this.statusCode = code; return this; },
    json(value) { this.body = value; return this; }, end() { return this; } };
  await share({ method: "GET", query: { op: "sweep", ...query }, headers: { authorization: "Bearer cron" } }, response);
  const taken = { models: deleted["shared-models"].splice(0), photos: deleted["build-photos"].splice(0) };
  return { status: response.statusCode, body: response.body, taken, logged: logged.splice(0) };
};
"""


def test_a_sweep_that_would_take_most_of_what_it_saw_takes_nothing() -> None:
    # A sweep deletes what no row owns. Rows read back empty and ok (a wrong
    # key under RLS, a PostgREST quirk) said nobody owns anything, and the
    # daily sweep deleted every model's files and every person's photos
    # (lead, 2026-11-07). An unscoped run that would take more than a
    # quarter of what it looked at now takes nothing, logs why and says it.
    got = node(SWEEP_HARNESS + r"""
const out = {};
out.empty = await sweep({});
// An ordinary day: one model and one photo with no row.
missing = ["Model00007", "Photo00003"];
out.ordinary = await sweep({});
// Asked of named files, the asker's: all of them go, rows or none.
missing = null;
out.scoped = await sweep({ only: "Model00001,Model00002,Model00003,Model00004,Model00005",
  photos: "Photo00001,Photo00002,Photo00003,Photo00004,Photo00005" });
console.log(JSON.stringify(out));
""")
    empty = got["empty"]
    assert empty["status"] == 200
    assert empty["taken"] == {"models": [], "photos": []}, empty["taken"]
    assert empty["body"]["looked_at"] == 24 and empty["body"]["removed"] == [] and empty["body"]["kept"] == 24
    assert "would remove 24 of the 24" in empty["body"]["held"]
    assert empty["body"]["photos"]["removed"] == [] and "would remove 24 of the 24" in empty["body"]["photos"]["held"]
    assert any(line.startswith("sweep: models' files held:") for line in empty["logged"]), empty["logged"]
    assert any(line.startswith("sweep: build photos held:") for line in empty["logged"]), empty["logged"]

    ordinary = got["ordinary"]
    assert sorted(ordinary["taken"]["models"]) == ["Model00007.mpd", "Model00007.png"]
    assert sorted(ordinary["taken"]["photos"]) == ["Photo00003.card.jpg", "Photo00003.jpg"]
    assert "held" not in ordinary["body"] and "held" not in ordinary["body"]["photos"]
    assert not any("held" in line for line in ordinary["logged"])

    scoped = got["scoped"]
    assert len(scoped["taken"]["models"]) == 10 and len(scoped["taken"]["photos"]) == 10, scoped["taken"]
    assert "held" not in scoped["body"] and "held" not in scoped["body"]["photos"]


def test_a_deleted_links_files_go_however_many() -> None:
    # Every check deletes its throwaway account, and its models' rows with
    # it; their files stayed, and one night of checks left more than the
    # quarter the sweep may take unasked: it held, and failed, two days
    # running (11-22). A deleted row now says so (supabase/models_gone.sql),
    # and those links' files go whatever their number. The quarter still
    # holds for files nothing accounts for, rows read back empty included.
    got = node(SWEEP_HARNESS + r"""
const out = {};
// Half the models deleted with their accounts: their rows gone, each noted.
missing = ["Model00001", "Model00002", "Model00003", "Model00004", "Model00005", "Model00006"];
goneLinks = missing.slice();
out.night = await sweep({});
// The same, with nothing noted (before models_gone.sql): held, as before.
goneLinks = [];
out.unnoted = await sweep({});
// Rows read back empty: only the two noted links' files go.
missing = null;
goneLinks = ["Model00001", "Model00002"];
out.empty = await sweep({});
console.log(JSON.stringify(out));
""")
    night = got["night"]
    assert night["status"] == 200 and "held" not in night["body"], night["body"]
    assert sorted(night["taken"]["models"]) == sorted(f"Model0000{n}.{ext}" for n in range(1, 7) for ext in ("mpd", "png"))
    assert night["body"]["kept"] == 12

    unnoted = got["unnoted"]
    assert unnoted["taken"]["models"] == [] and "would remove 12 of the 24" in unnoted["body"]["held"]

    empty = got["empty"]
    assert "would remove 20 of the 20" in empty["body"]["held"], empty["body"]
    assert sorted(empty["taken"]["models"]) == ["Model00001.mpd", "Model00001.png", "Model00002.mpd", "Model00002.png"]


def test_a_sweep_lists_by_name_and_a_scoped_one_only_what_it_names() -> None:
    # storage.search walks every name before an offset one at a time, so a
    # list paged by growing offsets cost page k k pages; and a check's sweep
    # of two links listed all three buckets whole (dbload, 12-22). The daily
    # sweep now pages by the name after the last, and a scoped one asks for
    # each named link's own names alone.
    got = node(SWEEP_HARNESS + r"""
const out = {};
// 2,500 models' files, past two pages: every one looked at, never an offset.
modelFiles = Array.from({ length: 2500 }, (_, n) => listed(`Many${String(n).padStart(6, "0")}.mpd`));
missing = [];
out.daily = await sweep({});
out.dailyLists = listsAsked.splice(0);
modelFiles = models.flatMap((id) => [listed(`${id}.mpd`), listed(`${id}.png`)]);
missing = null;
out.scoped = await sweep({ only: "Model00001,Model00002", photos: "Photo00001" });
out.scopedLists = listsAsked.splice(0);
out.photosOnly = await sweep({ photos: "Photo00002" });
out.photosOnlyLists = listsAsked.splice(0);
console.log(JSON.stringify(out));
""")
    daily = got["daily"]
    assert daily["status"] == 200 and daily["body"]["looked_at"] == 2500, daily["body"]
    assert daily["body"]["photos"]["looked_at"] == 24, daily["body"]
    models = [one for one in got["dailyLists"] if one["bucket"] == "shared-models"]
    assert len(models) == 3 and [bool(one.get("cursor")) for one in models] == [False, True, True], models
    assert all(one["prefix"] == "" and "offset" not in one for one in got["dailyLists"]), got["dailyLists"]

    scoped = got["scoped"]
    assert sorted(scoped["body"]["removed"]) == ["Model00001.mpd", "Model00001.png", "Model00002.mpd", "Model00002.png"]
    assert sorted(scoped["body"]["photos"]["removed"]) == ["Photo00001.card.jpg", "Photo00001.jpg"]
    asked = sorted((one["bucket"], one["prefix"]) for one in got["scopedLists"])
    assert asked == sorted([(bucket, f"{id}.") for bucket in ("shared-models", "shared-thumbs", "shared-clips")
                            for id in ("Model00001", "Model00002")] + [("build-photos", "Photo00001.")]), asked

    # Photos alone: no model's bucket is listed at all.
    assert [(one["bucket"], one["prefix"]) for one in got["photosOnlyLists"]] == [("build-photos", "Photo00002.")]
    assert got["photosOnly"]["body"]["looked_at"] == 0


def test_how_much_a_sweep_may_take_unasked() -> None:
    got = node(r"""
import { SWEEP_FLOOR, SWEEP_SHARE, sweepHeld } from "./api/_cron.js";
const at = (looked, gone) => Boolean(sweepHeld(looked, gone));
console.log(JSON.stringify({ floor: SWEEP_FLOOR, share: SWEEP_SHARE,
  held: [at(0, 0), at(6, 2), at(8, 4), at(8, 5), at(100, 25), at(100, 26), at(1000, 250), at(1000, 1000)] }));
""")
    # A quarter of what it looked at, and two orphans' files (four) whatever
    # the bucket's size.
    assert got["floor"] == 4 and got["share"] == 0.25
    assert got["held"] == [False, False, False, True, False, True, False, True]
    builds = (ROOT / "api/_builds.js").read_text()
    share = (ROOT / "api/share.js").read_text()
    # Both sweeps, unscoped only.
    assert 'only.length ? "" : sweepHeld(files.length, gone.length)' in builds
    assert 'scoped ? "" : sweepHeld(files.length - knownGone.length, unknownGone.length)' in share

def test_the_copy_is_served_kept_and_deleted_with_its_photo() -> None:
    builds = (ROOT / "api/_builds.js").read_text()
    # Asked for with size=card; kept beside the photo when it is posted, made
    # the first time for one posted before; deleted with it however it goes.
    assert '{ card: String(request.query?.size || "") === "card" }' in PEOPLE
    assert "await putFile(PHOTOS, cardName(id), made.card.bytes" in builds
    assert builds.count("deleteFiles(PHOTOS, [photoName(id), cardName(id)])") == 2
    assert "${one.id}.card.jpg" in (ROOT / "api/_erase.js").read_text()


def test_a_gallery_card_counts_likes_comments_and_remixes_and_never_says_0() -> None:
    """The gallery's card ends in Like, comments and Remix, each with its count once
    there is one (the lead, 2026-11-23). None says 0: sixteen cards of "♡0 💬0 ⑂0"
    read as a dead site (APP_UX13 feedcards), and a card with no parts says no size."""
    said = node("""
import { cardHtml } from "./web/card.js";
const model = { id: "AbCdEfGh12", name: "Cactus", parts: 37, author: "Brickworks", likes: 3, comments: 0, remixes: 0 };
console.log(JSON.stringify({ gallery: cardHtml(model, { like: true }), elsewhere: cardHtml(model, {}),
  none: cardHtml({ ...model, likes: 0, parts: 0 }, { like: true }) }));
""")
    social = said["gallery"][said["gallery"].index('<div class="social">'):]
    assert re.search(r'data-like="AbCdEfGh12"[^>]*>.*?<span class="n" aria-hidden="true">3</span></button>', social)
    assert social.count('<span class="n') == 1, "only the like's count: none for the comments' and the remixes' 0"
    assert 'href="/m/AbCdEfGh12#comments"' in social and 'href="/app" rel="nofollow" data-app="/app?copy=AbCdEfGh12"' in social, "each still there"
    assert 'aria-label="Comments on Cactus"' in social, "a screen reader hears no 0"
    for card in said.values():
        assert not re.search(r'>0<|>0 ', card), "no 0 anywhere on a card"
    assert '<span class="parts">' not in said["none"] and "37 parts" in said["gallery"]
