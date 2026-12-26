"""A challenge's title and brief in German, French and Spanish (sitefixA,
2026-12-11; sitewalk's TEN #3: the month's challenge was English mid-page
on /de, /fr and /es).

supabase/challenge_words.sql goes into the live project, so it may only
add: one nullable column, its check, and new functions the service role
alone runs; no function another file made is replaced. The pages read the
words through challenge_words and are the same as before while it is not
there (a 404 is no words); with them, a copy says the challenge in its
language and marks only English it falls back to as lang="en". The
console takes the words for a new challenge and for one already set.
(The file's behaviour on a real Postgres: bench/results/sitefixA-2026-12-11/sqlcheck.mjs.)
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SQL = (ROOT / "supabase/challenge_words.sql").read_text(encoding="utf-8")


def code(text: str) -> str:
    return "\n".join(line.split("--", 1)[0] for line in text.splitlines())


def node(script: str) -> object:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stdout + done.stderr
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_file_only_adds() -> None:
    body = code(SQL).lower()
    assert "drop " not in body and "alter column" not in body and "rename" not in body and "truncate" not in body
    assert re.findall(r"alter table public\.(\w+) add column if not exists (\w+) (\w+)", body) == [
        ("challenges", "words", "jsonb")]
    made = re.findall(r"create or replace function public\.([a-z_]+)\(", body)
    assert made == ["challenge_words_ok", "challenge_words", "challenge_words_set"]
    # None of them is a function another file made (no body taken from the repo).
    for other in sorted((ROOT / "supabase").glob("*.sql")):
        if other.name == "challenge_words.sql":
            continue
        theirs = set(re.findall(r"create or replace function public\.([a-z_]+)\(", other.read_text(encoding="utf-8").lower()))
        assert not theirs & set(made), other.name
    # Only the service role runs them.
    for name in made:
        assert re.search(rf"revoke all on function public\.{name}\([^)]*\) from public, anon, authenticated;", body), name
        assert re.search(rf"grant execute on function public\.{name}\([^)]*\) to service_role;", body), name
    # Its fill writes the new column alone, and only where it is still empty.
    for update in re.findall(r"update public\.challenges set (.*?);", body, re.S):
        assert update.startswith("words = ") and "words is null" in update and " title = " in update, update


def test_the_challenge_and_the_quick_builds_open_now_are_said_in_each_language() -> None:
    # As production had them on 2026-12-11 (the lead's read): the month's
    # challenge and both weekly quick builds, each by id and title, each
    # language's title and brief within what challenge_words_ok allows.
    fills = re.findall(r"update public\.challenges set words = \$words\$(.*?)\$words\$::jsonb\s+where id = (\d+) and title = '((?:[^']|'')*)' and words is null;",
                       SQL, re.S)
    named = {int(id_): title.replace("''", "'") for _, id_, title in fills}
    assert named == {109: "Winter village", 739: "Tiny workshop", 740: "What's in the box"}
    for words, id_, _ in fills:
        said = json.loads(words)
        assert set(said) == {"de", "fr", "es"}, id_
        for code, one in said.items():
            assert set(one) == {"title", "brief"} and 1 <= len(one["title"].strip()) <= 80 and 1 <= len(one["brief"].strip()) <= 600
            # French keeps a no-break space before : and ?, as the site's copies do.
            if code == "fr":
                assert not re.search(r" [:?]", one["title"] + one["brief"]), (id_, one)
    # A quick build's words reach its pages too: its own page, and the week
    # wherever it is named (promptNow: the hub's week, the home's line, the
    # studio's first screen; test_the_weeks_quick_build_carries_its_words...).
    api = (ROOT / "api/_challenges.js").read_text(encoding="utf-8")
    assert "prompt: worded(prompt, await challengeWords([prompt.id]))" in api
    assert "challengeWords([open.id])" in (ROOT / "api/_prompts.js").read_text(encoding="utf-8")
    page = (ROOT / "web/challenge.js").read_text(encoding="utf-8")
    assert 'challengeInto($("week-title"), week, "title")' in page and 'challengeInto($("title"), p, "title")' in page
    assert 'const [title, brief] = [challengeSaid(week, "title"), challengeSaid(week, "brief")];' in (ROOT / "web/home-feed.js").read_text(encoding="utf-8")
    assert "challengeWordsAsked(given.words)" in (ROOT / "api/admin.js").read_text(encoding="utf-8").split("async function setPrompt", 1)[1]


def test_a_copy_says_the_challenge_in_its_language_and_marks_english_it_falls_back_to() -> None:
    if shutil.which("node") is None:
        return
    said = node("""
const card = await import('./web/card.js');
const feed = await import('./web/home-feed.js');
const c = { id: 3, title: 'Off-world October', brief: 'Go where there are no roads.', state: 'open',
  starts_on: '2026-10-01', ends_on: '2026-10-31',
  words: { de: { title: 'Oktober auf fremden Welten', brief: 'Fahre dorthin, wo es keine Straßen gibt.' } } };
const out = {};
for (const code of ['en', 'de', 'fr']) {
  globalThis.brickworksLang = { code, locale: code, say: (w) => w };
  out[code] = { title: card.challengeSaid(c, 'title'), line: card.challengeLineHtml(c), post: feed.challengePostHtml(c) };
}
delete globalThis.brickworksLang;
console.log(JSON.stringify(out));""")
    assert said["en"]["title"] == {"text": "Off-world October", "lang": ""}
    assert said["de"]["title"] == {"text": "Oktober auf fremden Welten", "lang": ""}
    assert said["fr"]["title"] == {"text": "Off-world October", "lang": ' lang="en"'}
    assert '<h3 class="post-title" id="challenge-h">Oktober auf fremden Welten</h3>' in said["de"]["post"]
    assert '<span id="challenge-brief">Fahre dorthin, wo es keine Straßen gibt.</span>' in said["de"]["post"]
    assert '<h3 class="post-title" id="challenge-h" lang="en">Off-world October</h3>' in said["fr"]["post"]
    assert '<h3 class="post-title" id="challenge-h">Off-world October</h3>' in said["en"]["post"]
    assert '>Oktober auf fremden Welten</a>' in said["de"]["line"] and ' lang="en">Off-world October</a>' in said["fr"]["line"]


def test_the_weeks_quick_build_carries_its_words_wherever_it_is_named() -> None:
    """uxaudit12 #4: German Welcome back said "Tiny workshop" under German
    headings while /de/challenge?id=739 said "Werkstatt": ?op=studio_start
    answered the week's quick build without its words. Now the week as
    promptNow, prompt_of and a publish's entry name it carries them, so the
    studio's first screen, the copy's notice, Share's box and its entry line
    draw the person's language; a notice of it says its title in the
    language asked."""
    if shutil.which("node") is None:
        return
    said = node("""
process.env.SUPABASE_URL = "https://db.test";
process.env.SUPABASE_SECRET_KEY = "k";
const words = { de: { title: "Kleine Werkstatt", brief: "Eine Werkstatt auf einer 8×8-Platte." } };
const week = { id: 739, title: "Tiny workshop", brief: "Somebody's workshop on an 8×8 plate.", starts_on: "2026-12-07",
  ends_on: "2026-12-13", state: "open", test: false, template: "Template01", entries: 0 };
let wordsRead = true;
globalThis.fetch = async (url, init = {}) => {
  const name = new URL(url).pathname.replace("/rest/v1/rpc/", "");
  const answer = name === "prompt_list" ? [week] : name === "prompt_of" ? week
    : name === "prompt_enter" ? { entered: true } : name === "challenge_words" && wordsRead ? { 739: words } : null;
  return new Response(JSON.stringify(answer), { status: answer === null ? 404 : 200 });
};
const { promptNow, promptOf, promptOnPublish } = await import("./api/_prompts.js");
const { studioStart } = await import("./api/_notifications.js");
let body = null;
const response = { setHeader() {}, status() { return this; }, json(given) { body = given; return this; } };
await studioStart({ query: { lang: "de" }, headers: {} }, response, { origin: "https://x" });
const out = { start: body.prompt, now: await promptNow("https://x", false), of: await promptOf("https://x", "Template01"),
  entered: await promptOnPublish("https://x", "owner", "Copy000001", "Template01", false) };
wordsRead = false;
out.before = await promptNow("https://x", false);
console.log(JSON.stringify(out));""")
    for where in ("start", "now", "of", "entered"):
        assert said[where]["words"]["de"]["title"] == "Kleine Werkstatt", where
        assert said[where]["title"] == "Tiny workshop", where
    # Before supabase/challenge_words.sql (no words read), as it was set.
    assert "words" not in said["before"] and said["before"]["title"] == "Tiny workshop"


def test_a_challenge_s_own_link_has_its_head_in_the_language() -> None:
    if shutil.which("node") is None:
        return
    said = node("""
const { challengeHead } = await import('./api/_challenges.js');
const { inLanguage, siteWords } = await import('./api/_directory.js');
const html = '<title>x</title><meta name="description" content="x"><meta property="og:title" content="x">';
const page = { id: 3, title: 'Off-world October', brief: 'Go where there are no roads.', starts_on: '2026-10-01',
  ends_on: '2026-10-31', state: 'open',
  words: { de: { title: 'Oktober auf fremden Welten', brief: 'Fahre dorthin, wo es keine Straßen gibt.' } } };
const de = inLanguage('de', siteWords('de'), () => challengeHead(html, 'https://b.test', page, false, 'de'));
const fr = inLanguage('fr', siteWords('fr'), () => challengeHead(html, 'https://b.test', page, false, 'fr'));
console.log(JSON.stringify({ de, fr }));""")
    assert "Oktober auf fremden Welten" in said["de"] and "Fahre dorthin" in said["de"] and "Off-world" not in said["de"]
    assert "Off-world October" in said["fr"]


def test_the_api_reads_the_words_and_says_none_before_the_file() -> None:
    text = (ROOT / "api/_challenges.js").read_text(encoding="utf-8")
    # One read for the hub's challenge, the next and the past; the strip's
    # line; the head of /challenge?id=N. The read itself is api/_prompts.js's,
    # where the week's quick build is named with its words.
    prompts = (ROOT / "api/_prompts.js").read_text(encoding="utf-8")
    assert 'db("rpc/challenge_words"' in prompts and ".catch(() => null)" in prompts
    assert "worded(challengeOf(origin, page, wins, rounds), said)" in text
    assert "await challengeWords([row.id])" in text and "worded(page, await challengeWords([page.id]))" in text


def test_the_console_takes_the_words() -> None:
    if shutil.which("node") is None:
        return
    said = node("""
const { challengeWordsAsked } = await import('./api/_console_challenges.js');
const ok = challengeWordsAsked({ de: { title: '  Winterdorf ', brief: 'Häuser unter Schnee.' }, fr: { title: '', brief: '' } });
const half = challengeWordsAsked({ es: { title: 'Pueblo de invierno', brief: '' } });
const long = challengeWordsAsked({ fr: { title: 'x'.repeat(81), brief: 'b' } });
console.log(JSON.stringify({ ok, half, long, none: challengeWordsAsked(undefined) }));""")
    assert said["ok"] == {"words": {"de": {"title": "Winterdorf", "brief": "Häuser unter Schnee."}}}
    assert said["half"]["error"].startswith("Spanish:") and said["long"]["error"].startswith("French:")
    assert said["none"] == {"words": {}}
    admin = (ROOT / "api/admin.js").read_text(encoding="utf-8")
    assert "challenge_words: challengeWordsSet" in admin and "challengeWordsAsked(given.words)" in admin
    assert 'challenge_words: (q, b) => ["challenge"' in (ROOT / "api/_console.js").read_text(encoding="utf-8")
    page = (ROOT / "web/admin-challenges.js").read_text(encoding="utf-8")
    assert 'op: "challenge_words"' in page and "supabase/challenge_words.sql is not applied" in page
