"""Talk, the builders' forum (docs/SOCIAL.md section 10), held to what it promises.

supabase/talk.sql goes into the live project, so it may only add: its own talk_* tables,
none a client may read or write, and functions only the server's key runs (the push
triggers no one). tools/talk_try.sql proves who may do what in a rolled-back dry run, and
tools/web/talk_flow.mjs drives the pages; here, that the rules are the ones written and
that what somebody types never becomes markup, a link to another site dressed as ours,
a broken feed or a script on the page.
"""

from __future__ import annotations

import json
import re
import subprocess
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SQL = (ROOT / "supabase/talk.sql").read_text()
TABLES = ["talk_threads", "talk_posts", "talk_follows", "talk_reads", "talk_mentions", "talk_reports", "talk_bans"]
FUNCTIONS = re.findall(r"create or replace function public\.([a-z_]+)\(([^)]*)\)(.*?)\n\$\$;", SQL, re.S)


def code(text: str) -> str:
    return "\n".join(line.split("--", 1)[0] for line in text.splitlines())


def node(script: str) -> object:
    said = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, check=True,
                          capture_output=True, text=True, timeout=60)
    return json.loads(said.stdout)


def replaced(text: str, name: str) -> str:
    start = text.index(f"create or replace function public.{name}(")
    return text[start:text.index("\n$$;", start)]


def test_the_file_only_adds() -> None:
    # push_collect, replaced whole below, writes push.sql's own tables.
    plain = code(SQL.replace(replaced(SQL, "push_collect"), "")).lower()
    for word in ("drop table", "drop function", "drop column", "truncate", "rename ", "alter column"):
        assert word not in plain, f"talk.sql says {word}"
    assert re.findall(r"create table if not exists public\.([a-z_]+)", plain) == TABLES
    assert re.findall(r"alter table public\.([a-z_]+) (.*);", plain) == [(t, "enable row level security") for t in TABLES]
    for verb, table in re.findall(r"\b(update|delete from|insert into) public\.([a-z_]+)", plain):
        assert table in TABLES, f"talk.sql's {verb} reaches {table}"
    assert set(re.findall(r"drop trigger if exists ([a-z_]+) on public\.([a-z_]+)", plain)) == {
        ("talk_push_on_post", "talk_posts"), ("talk_push_on_mention", "talk_mentions")}
    assert [name for name, _, _ in FUNCTIONS if not name.startswith("talk_")] == ["notification_rows", "push_collect"]


def test_push_collect_pushes_talk_and_all_it_did() -> None:
    # push_2.sql's body with Talk's kinds, a post's key and a thread's own
    # "last" (one push a thread), and nothing else; made only where push_2.sql
    # made one, so applying that file later is never refused for nothing.
    before = replaced((ROOT / "supabase/push_2.sql").read_text(), "push_collect")
    after = before.replace("r.item->>'challenge', '')", "r.item->>'challenge', r.item->>'post', '')").replace(
        "'photo', 'remix', 'result')", "'photo', 'remix', 'result', 'talk_reply', 'talk_mention')").replace(
        "'last:' || coalesce(nullif(w.model, ''), w.kind) || '@'",
        "'last:' || coalesce(nullif(w.model, ''),\n                                    case when w.kind in ('talk_reply', 'talk_mention') "
        "then 'talk-' || (w.item->>'thread') end,\n                                    w.kind) || '@'")
    assert after != before and replaced(SQL, "push_collect") == after
    guard = SQL[SQL.index("do $do$"):SQL.index("$do$;")]
    assert "if to_regprocedure('public.push_collect(uuid, integer)') is null then" in guard and "return;" in guard
    later = [line.split("\t") for line in (ROOT / "supabase/later.tsv").read_text().splitlines()
             if line.strip() and not line.startswith("#")]
    row = ["push_2.sql", "push_collect", "talk.sql", "'talk-' || (w.item->>'thread')"]
    assert row in later and row[3] not in before and row[3] in after
    said = node("""
import { KINDS, pushSaid } from "./api/_push.js";
const row = { kind: "talk_reply", at: "2026-11-22T10:00:00Z", thread: 12, post: 40, title: "<b>Sports car</b>", yours: true,
  said: "Nice", by: { name: "Bea", handle: "bea" } };
console.log(JSON.stringify({ kinds: KINDS, en: pushSaid(row, "en", "https://brickworks.diy", 2),
  de: pushSaid({ ...row, kind: "talk_mention" }, "de") }));
""")
    assert {"talk_reply", "talk_mention"} <= set(said["kinds"])
    assert said["en"] == {"title": "Talk: <b>Sports car</b>", "body": "Bea replied in your thread\nNice\n2 more on its page",
                          "url": "https://brickworks.diy/talk/t/12#post-40", "tag": "talk-12"}
    assert said["de"]["tag"] == "talk-12" and said["de"]["url"] == "https://brickworks.diy/talk/t/12#post-40"


def test_notification_rows_keeps_every_row_it_gave() -> None:
    # Replaced as challenge_notices.sql and announce.sql did: announce.sql's
    # body whole, then Talk's rows; supabase/later.tsv refuses announce.sql
    # applied again alone once the live one says talk_notice_rows(.
    def body(text: str) -> str:
        start = text.index("create or replace function public.notification_rows(")
        return text[start:text.index("\n$$;", start)]
    before = body((ROOT / "supabase/announce.sql").read_text())
    assert body(SQL) == before + ("\n    union all\n    -- Talk: a new post in a thread the viewer follows, and one naming them."
                                  "\n    select * from public.talk_notice_rows(viewer, since, until)")
    later = [line.split("\t") for line in (ROOT / "supabase/later.tsv").read_text().splitlines()
             if line.strip() and not line.startswith("#")]
    assert ["announce.sql", "notification_rows", "talk.sql", "talk_notice_rows("] in later


def test_no_client_reaches_a_table() -> None:
    plain = code(SQL).lower()
    for table in TABLES:
        assert f"revoke all on public.{table} from public, anon, authenticated, service_role;" in plain
    assert not re.search(r"grant [a-z, ]+ on (table )?public\.talk_", plain), "a Talk table is granted to somebody"
    assert "create policy" not in plain, "a policy would open a table its revoke closed"


def test_every_function_is_the_servers_alone() -> None:
    assert len(FUNCTIONS) >= 30
    internal = {"talk_push", "talk_push_on_post", "talk_push_on_mention", "push_collect"}
    for name, args, body in FUNCTIONS:
        head = body.split("$$")[0]
        types = ", ".join(re.sub(r"\s+default\s.*$", "", part.strip()).split()[1] for part in args.split(",") if part.strip())
        assert re.search(rf"revoke all on function public\.{name}\({re.escape(types)}\) from public, anon, authenticated", SQL), name
        granted = re.search(rf"grant execute on function public\.{name}\([^)]*\) to ([a-z_, ]+);", SQL)
        if name in internal:
            assert granted is None and re.search(rf"revoke all on function public\.{name}\([^)]*\) from [a-z, ]*service_role;", SQL), name
        else:
            assert granted and granted.group(1) == "service_role", f"{name} is granted to {granted and granted.group(1)}"
        if "security definer" in head:
            assert "set search_path = public" in head, f"{name} runs as its owner without its own search path"
        else:
            assert "immutable" in head, f"{name} runs as its caller and is not a pure function"


def test_a_link_to_another_site_is_never_one_of_ours() -> None:
    said = node("""
import { linkOf, bodyHtml, embedsIn } from "./api/_talk.js";
const hosts = new Set(["brickworks.diy"]);
const tried = ["https://brickworks.diy//elsewhere.example/x", "https://brickworks.diy/\\\\elsewhere.example/x",
  "https://elsewhere.example/m/AbCdEfGhIj", "javascript:alert(1)", "https://brickworks.diy.elsewhere.example/m/AbCdEfGhIj",
  "https://user@elsewhere.example/m/AbCdEfGhIj", "ftp://brickworks.diy/m/AbCdEfGhIj"];
console.log(JSON.stringify({
  links: tried.map((one) => linkOf(one, hosts)),
  html: bodyHtml(tried.join(" "), [], hosts),
  model: embedsIn("Look at https://brickworks.diy/m/AbCdEfGhIj?step=3.", hosts)[0],
  app: linkOf("https://brickworks.diy/de/app?view=AbCdEfGhIj&step=2", hosts),
  set: linkOf("https://brickworks.diy/library/set/6080-1", hosts),
  part: linkOf("https://rebrickable.com/parts/3001/brick-2-x-4/", hosts),
  embeds: embedsIn("https://brickworks.diy/m/AbCdEfGhIj https://brickworks.diy/m/AbCdEfGhIj (https://brickworks.diy/challenge?id=7).", hosts),
}));
""")
    assert said["links"] == [None] * 7
    assert "<a " not in said["html"], said["html"]
    assert said["model"] == {"href": "/m/AbCdEfGhIj?step=3", "kind": "step", "model": "AbCdEfGhIj", "step": 3}
    assert said["app"] == {"href": "/de/app?view=AbCdEfGhIj&step=2", "kind": "step", "model": "AbCdEfGhIj", "step": 2}
    assert said["set"] == {"href": "/library/set/6080-1", "kind": "set", "set": "6080-1"}
    assert said["part"] == {"kind": "part", "part": "3001"}
    assert [one["kind"] for one in said["embeds"]] == ["model", "challenge"], "a model pasted twice is one card; the bracket is the sentence's"


def test_what_is_typed_is_never_markup() -> None:
    said = node("""
import { bodyHtml, cleanPost, cleanTitle, threadRowHtml, postHtml } from "./api/_talk.js";
const bad = '<img src=x onerror=alert(1)> "quoted" \\u202eevil </script>';
const thread = { id: 5, title: bad, said: bad, board: "help", by: { name: bad, handle: "x" }, at: "2026-10-01T00:00:00Z",
  last_at: "2026-10-01T00:00:00Z", last_by: { name: bad, handle: "y" }, replies: 1 };
const post = { id: 9, body: bad + " @bea", by: bad, handle: "x", at: "2026-10-01T00:00:00Z", first: false,
  mentions: [{ handle: "bea", name: '"><b>Bea' }] };
console.log(JSON.stringify({ body: bodyHtml(post.body, post.mentions), row: threadRowHtml(thread), post: postHtml(post),
  clean: cleanPost("a\\u202eb\\u0000c\\n\\n\\n\\nd"), title: cleanTitle("two\\nlines"), empty: cleanPost("   \\n "),
  spaces: cleanPost("a\\u2003\\u3000b\\u2060c\\ufeffd\\u00a0 e\\u2028f"), invisible: cleanPost("\\u200b\\u2060\\ufeff\\u3000"),
  title_spaces: cleanTitle("\\u2003Two\\u3000words\\u2060"),
  long: cleanPost("x".repeat(4001)), longest: cleanPost("😀".repeat(4000)) }));
""")
    for where in ("body", "row", "post"):
        assert "<img" not in said[where] and "</script" not in said[where] and "<b>" not in said[where], where
    assert "&lt;img src=x onerror=alert(1)&gt;" in said["body"]
    assert 'title="&quot;&gt;&lt;b&gt;Bea"' in said["body"] and 'class="mention" href="/u/bea"' in said["body"]
    assert said["clean"] == {"text": "a b c\n\nd"}
    assert said["title"] == {"text": "two lines"}
    assert said["spaces"] == {"text": "a b c d e\nf"}, "every kind of space one space, a line separator a line"
    assert "trouble" in said["invisible"], "only invisible characters is nothing said"
    assert said["title_spaces"] == {"text": "Two words"}
    assert "trouble" in said["empty"] and "trouble" in said["long"]
    assert said["longest"] == {"text": "😀" * 4000}, "4,000 characters as the database counts them, not UTF-16 units"


def test_a_feed_is_xml_and_a_page_keeps_its_script() -> None:
    said = node("""
import { rssOf, threadSchema } from "./api/_talk.js";
const bad = "</script><script>alert(1)</script> & ]]> \\u0001 \\ud83d";
const thread = { id: 5, title: bad, said: bad, board: "help", by: { name: bad, handle: "x" }, at: "2026-10-01T00:00:00Z",
  last_at: "2026-10-01T00:00:00Z", replies: 1 };
const page = { thread, posts: [{ id: 1, body: bad, by: bad, handle: "x", at: "2026-10-01T00:00:00Z", first: true },
  { id: 2, body: bad, by: bad, handle: "y", at: "2026-10-02T00:00:00Z" }] };
console.log(JSON.stringify({ rss: rssOf([thread], { origin: "https://brickworks.diy", board: "help", lang: "de" }),
  schema: threadSchema(page, "https://brickworks.diy", "https://brickworks.diy/talk/t/5") }));
""")
    # A lone half of a pair is no UTF-8: Node sends U+FFFD for it, this a "?".
    feed = ET.fromstring(said["rss"].encode("utf-8", errors="replace"))
    item = feed.find("channel/item")
    assert item is not None and item.findtext("title").startswith("</script>")
    assert item.findtext("link") == "https://brickworks.diy/de/talk/t/5/script-script-alert-1-script", "German's feed, German's pages"
    assert feed.find("channel/{http://www.w3.org/2005/Atom}link").get("href") == "https://brickworks.diy/de/talk/b/help.rss"
    assert "</script" not in said["schema"].lower()
    schema = json.loads(said["schema"])
    assert schema["@type"] == "DiscussionForumPosting" and schema["headline"].startswith("</script>")
    assert schema["comment"][0]["@type"] == "Comment"


def test_the_house_writes_as_itself() -> None:
    # The first threads are the house's own (never as made-up people), on
    # production only, and a person can tell (by_house).
    talk = (ROOT / "api/_talk.js").read_text()
    seeds = node('import { HOUSE_THREADS } from "./api/_talk.js"; console.log(JSON.stringify(HOUSE_THREADS));')
    assert {one["board"] for one in seeds} <= {"show", "help", "ideas", "challenges", "news"} and len(seeds) >= 4
    assert all(set(one) == {"seed", "board", "title", "said"} for one in seeds), "a seed names who wrote it"
    assert 'if (!tests && process.env.VERCEL_ENV !== "production") return;' in talk
    body = re.search(r"create or replace function public\.talk_seed\(.*?\n\$\$;", SQL, re.S).group(0)
    assert "house uuid := public.talk_house();" in body and "if house is null" in body
    assert "values (p_board, p_title, house, p_seed, coalesce(p_test, false))" in body
    assert "values (t, house, p_said, true)" in body, "a seed's first post is the house's"
    assert "x.seed = p_seed and x.test = coalesce(p_test, false)" in body, "a seed is written once a pool"


def test_a_challenges_row_shows_its_picture_else_its_month() -> None:
    """The challenges' board was a column of one icon (sitebold, 2026-11-23): a challenge's
    row shows its picture once it has one (its cover or top entry), else its month."""
    said = node("""
import { threadRowHtml } from "./api/_talk.js";
const now = Date.parse("2026-11-20T12:00:00Z");
const row = (challenge) => threadRowHtml({ id: 7, title: "Castles", board: "challenges", by: { name: "Brickworks", handle: "brickworks" },
  at: "2026-11-01T00:00:00Z", replies: 0, challenge }, { now });
const months = (from, to) => ({ id: 119, title: "Castles", starts_on: from, ends_on: to });
console.log(JSON.stringify({
  pictured: row({ ...months("2026-11-01", "2026-11-30"), card: { id: "AbCdEfGh12", has_image: true, has_thumb: true,
    updated_at: "2026-11-02T00:00:00Z" } }),
  open: row(months("2026-11-01", "2026-11-30")), soon: row(months("2027-10-01", "2027-10-31")),
  ran: row(months("2026-10-01", "2026-10-31")), none: row(null) }));
""")
    assert re.search(r'class="row-pic talk-row-pic"[^>]*><img src="/m/AbCdEfGh12\.webp\?v=\w+"', said["pictured"])
    assert "talk-month" not in said["pictured"] and "no-picture" not in said["pictured"]
    assert '<span class="talk-tile talk-month b-challenges open"><b>Nov</b></span>' in said["open"]
    assert '<span class="talk-tile talk-month b-challenges soon"><b>Oct</b></span>' in said["soon"]
    assert 'talk-month b-challenges ran"><b>Oct</b>' in said["ran"]
    # The month alone: a year on the tile read as a mistake.
    assert not any(year in said[k] for k in ("open", "soon", "ran") for year in (">2026<", ">2027<"))
    assert "talk-month" not in said["none"] and '<span class="talk-tile b-challenges">' in said["none"]


def test_other_months_challenges_fold_into_one_row() -> None:
    """Latest was eleven rows of challenges to come (sitewalk4, 2026-11-30): in a list of
    every board they are one row, their months and names in it; the open one and one
    talked about keep their own rows, and the Challenges board and a search list each."""
    said = node("""
import { rowsHtml } from "./api/_talk.js";
const now = Date.parse("2026-11-30T02:00:00Z");
const by = { name: "Brickworks", handle: "brickworks" };
const one = (id, title, from, to, more = {}) => ({ id, title, board: "challenges", by, at: "2026-11-22T00:00:00Z", replies: 0,
  challenge: { id, title, starts_on: from, ends_on: to }, ...more });
const threads = [
  { id: 152, title: "How do I brace this?", board: "help", by, at: "2026-11-27T00:00:00Z", replies: 0 },
  one(17, "Castles", "2027-10-01", "2027-10-31"), one(16, "Animals", "2027-09-01", "2027-09-30"),
  { id: 9, title: "What next?", board: "ideas", by, at: "2026-11-22T00:00:00Z", replies: 0 },
  one(2, "Winter village", "2026-12-01", "2026-12-31"), one(3, "Robots", "2026-10-01", "2026-10-31"),
  one(4, "Talked about", "2026-09-01", "2026-09-30", { replies: 3 }),
  one(1, "Microscale", "2026-11-01", "2026-11-30"),
];
const ids = (html) => [...html.matchAll(/data-(thread|fold)="(\\d+)"/g)].map((m) => `${m[1]}:${m[2]}`);
const latest = rowsHtml(threads, { now });
console.log(JSON.stringify({ latest, ids: ids(latest), board: ids(rowsHtml(threads, { now, board: "challenges" })),
  found: ids(rowsHtml(threads, { now, words: ["castles"] })),
  alone: ids(rowsHtml([threads[0], threads[1], threads[3]], { now })) }));
""")
    # The rest each where it was, the fold the list's foot: a line, not a thread's row (uxaudit7).
    assert said["ids"] == ["thread:152", "thread:9", "thread:4", "thread:1", "fold:4"]
    fold = re.search(r'<li class="talk-fold-foot"[^>]*>.*?</li>', said["latest"], re.S).group(0)
    assert re.search(r'<a class="talk-fold-go" href="/talk/b/challenges">', fold)
    assert "talk-row" not in fold and "<h3" not in fold and "talk-tile" not in fold
    # Those to come first, soonest first, then those that ran, newest first.
    names = re.findall(r'talk-fold-month">(\w+)</span> <span lang="en">([^<]+)<', fold)
    assert names == [("Dec", "Winter village"), ("Sept", "Animals"), ("Oct", "Castles"), ("Oct", "Robots")]
    assert ">4 more challenges<" in fold, "both to come and ran: neither word alone is true"
    assert said["board"] == [f"thread:{n}" for n in (152, 17, 16, 9, 2, 3, 4, 1)]
    assert said["found"] == [f"thread:{n}" for n in (152, 17, 16, 9, 2, 3, 4, 1)]
    # One alone is its own row: a row of one says less than the thread.
    assert said["alone"] == ["thread:152", "thread:17", "thread:9"]


def test_a_question_titled_by_its_first_line_is_not_said_twice() -> None:
    """A question from the studio is titled by its first line (share_panel.gd title_of), so a
    one-line one read "How should I build this?" twice in Talk's list (uxaudit7): the row says
    what follows the title, nothing when that is all, and a body that says more keeps it."""
    said = node("""
import { threadLineHtml, threadRowHtml } from "./api/_talk.js";
import { saidUnderTitle } from "./web/card.js";
const now = Date.parse("2026-11-30T02:00:00Z");
const by = { name: "BrickManBill", handle: "brickmanbill" };
const thread = (title, words) => ({ id: 152, title, said: words, board: "help", by, at: "2026-11-27T00:00:00Z", replies: 0 });
const one = thread("How should I build this?", "How should I build this?");
const more = thread("Which way does the hinge go?", "Which way does the hinge go?\\nI tried it both ways.");
const other = thread("Bracing a tall tower", "It wobbles above ten bricks.");
console.log(JSON.stringify({ line: threadLineHtml(one, { now }), row: threadRowHtml(one, { now }), more: threadLineHtml(more, { now }),
  other: threadLineHtml(other, { now }), cut: saidUnderTitle("A very long first line…", "A very long first line that went on\\nand more"),
  none: saidUnderTitle("", "Words"), same: saidUnderTitle("Hi there", "  Hi there  ") }));
""")
    for k in ("line", "row"):
        assert ">How should I build this?</a>" in said[k] and "talk-row-said" not in said[k], k
    assert '<p class="row-said talk-row-said">I tried it both ways.</p>' in said["more"]
    assert '<p class="row-said talk-row-said">It wobbles above ten bricks.</p>' in said["other"]
    assert said["cut"] == "and more" and said["none"] == "Words" and said["same"] == ""


def test_the_months_challenge_with_no_entries_says_how_to_enter() -> None:
    """The month's open challenge with nothing in it said only its brief (sitewalk4): with no
    entries its row says how to enter, in the app's own words for the button."""
    said = node("""
import { threadLineHtml } from "./api/_talk.js";
const now = Date.parse("2026-11-20T12:00:00Z");
const row = (challenge, words = []) => threadLineHtml({ id: 1, title: "Microscale", said: "A city in a hand.", board: "challenges",
  by: { name: "Brickworks", handle: "brickworks" }, at: "2026-11-01T00:00:00Z", replies: 0, challenge }, { now, words });
const month = (more = {}) => ({ id: 1, title: "Microscale", starts_on: "2026-11-01", ends_on: "2026-11-30", ...more });
console.log(JSON.stringify({ none: row(month({ entries: 0 })), some: row(month({ entries: 2 })), unknown: row(month()),
  soon: row({ ...month({ entries: 0 }), starts_on: "2026-12-01", ends_on: "2026-12-31" }), found: row(month({ entries: 0 }), ["city"]) }));
""")
    assert ('<p class="talk-row-enter">Build yours, then press <b>Enter Microscale</b> in Share.</p>'
            in said["none"])
    assert "A city in a hand." not in said["none"], "one line: the how in place of the brief"
    for k in ("some", "unknown", "soon", "found"):
        assert "talk-row-enter" not in said[k], k
        assert "A city in a hand." in said[k] or "city" in said[k], k


def test_a_room_nobody_has_answered_in_yet_says_no_zero() -> None:
    """Live Talk was six threads over a REPLIES column of zeros and five board tabs (community1,
    12-13): a list with no reply has no replies or views column, a count shows once it is one,
    and a board has its tab only once it holds ten threads (one room while small)."""
    said = node("""
import { boardTabsHtml, threadsHtml, talkingHtml } from "./api/_talk.js";
const now = Date.parse("2026-12-13T02:00:00Z");
const by = { name: "BrickManBill", handle: "brickmanbill" };
const t = (id, replies, views) => ({ id, title: `Thread ${id}`, said: "Words", board: "help", by, at: "2026-12-01T00:00:00Z",
  last_at: "2026-12-01T00:00:00Z", replies, views });
const quiet = threadsHtml({ listed: { threads: [t(1, 0, 4), t(2, 0, 0)], total: 2, pages: 1 }, now });
const lively = threadsHtml({ listed: { threads: [t(1, 2, 9), t(2, 0, 0)], total: 2, pages: 1 }, now });
console.log(JSON.stringify({ quiet, lively, small: boardTabsHtml({ counts: { help: 3, show: 9 } }),
  onBoard: boardTabsHtml({ board: "help", counts: { help: 3 } }), grown: boardTabsHtml({ counts: { help: 12, show: 2 } }),
  talking: talkingHtml([], [{ id: "abcdefghij", name: "Hut", author: "Bill" }], now) }));
""")
    assert 'class="talk-table quiet"' in said["quiet"] and ">Replies<" not in said["quiet"] and ">Views<" not in said["quiet"]
    assert ">0<" not in said["quiet"] and ">0<" not in said["lively"], "no count of none, anywhere"
    assert ">Replies<" in said["lively"] and "quiet" not in said["lively"] and "<b>2</b>" in said["lively"]
    assert said["small"] == "", "no row of tabs while no board holds ten threads"
    assert "All boards" in said["onBoard"] and "Help" in said["onBoard"] and "Show and tell" not in said["onBoard"]
    assert "Help" in said["grown"] and "Show and tell" not in said["grown"]
    assert "Nobody" not in said["talking"] and "Say something about it" in said["talking"]
