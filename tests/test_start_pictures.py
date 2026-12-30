"""The studio's start asks only for the pictures that are there (picguess,
2026-12-30).

Welcome back asked for /m/<link>.webp, guessed from a link, for each of a
signed-out browser's links and for the house in the village: a model shared
from the site has no .webp, so each was a 404 a visit, Vercel requests the
owner pays for, then a blank or a fallback. api/_notifications.js studioStart
now says which a link has: signed out, each counted link's has_image and
has_thumb (the app asks the one there, card_picture); signed in, their
house's picture as pictureOf names it (its .webp, else its page's .png, else
null, and the row wears the roof's mark). The app's side is
src/dev/picguess_probe.gd.
"""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# Three links: both pictures, its page's alone, none.
ASK = """
import { world, SESSION_READS } from './tests/fixtures/billing/world.mjs';
const w = await world();
const token = await w.signIn({ sub: "00000000-0000-4000-8000-0000000c0de1", email: "pic@example.com" });
const theWorld = globalThis.fetch;
const cards = { Pr0bePicB1: { has_image: true, has_thumb: true }, Pr0bePicP1: { has_image: true, has_thumb: false },
  Pr0bePicN1: { has_image: false, has_thumb: false } };
let house = "";
const asked = [];
globalThis.fetch = async (input, init = {}) => {
  const url = new URL(String(input));
  if (url.pathname === "/auth/v1/.well-known/jwks.json" || SESSION_READS.has(url.pathname)) return theWorld(input, init);
  asked.push(url.pathname + url.search);
  const json = (body) => new Response(JSON.stringify(body), { status: 200 });
  const q = url.searchParams;
  if (url.pathname === "/rest/v1/village_houses" && q.get("account")) {
    return json(house ? [{ plot: 7, model: house, test: false, placed_at: "2026-12-01T00:00:00Z", hidden_by: null,
      reports: null }] : []);
  }
  if (url.pathname === "/rest/v1/shared_models" && q.get("id")) {
    const given = q.get("id");
    const ids = given.startsWith("in.(") ? given.slice(4, -1).split(",") : [given.slice(3)];
    return json(ids.filter((id) => cards[id]).map((id) => ({ id, name: id, parts: 3, barred: false,
      updated_at: "2026-12-01T00:00:00Z", ...cards[id] })));
  }
  return json([]);
};
const { studioStart } = await import('./api/_notifications.js');
const answer = async (request) => {
  let body = null;
  const response = { setHeader() {}, status() { return this; }, json(given) { body = given; return this; } };
  await studioStart({ headers: {}, ...request }, response, { origin: "https://x" });
  return body;
};
const out = { links: (await answer({ query: { links: "Pr0bePicB1,Pr0bePicP1,Pr0bePicN1" } })).links, houses: {} };
for (const id of ["Pr0bePicB1", "Pr0bePicP1", "Pr0bePicN1"]) {
  house = id;
  out.houses[id] = (await answer({ query: {}, headers: { authorization: `Bearer ${token}` } })).village;
}
out.asked = asked.filter((one) => one.startsWith("/rest/v1/shared_models?id=eq."));
console.log(JSON.stringify(out));
"""


def node(script: str) -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=120, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stdout + done.stderr
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_start_is_told_which_picture_each_link_has() -> None:
    if shutil.which("node") is None:
        return
    said = node(ASK)
    links = {one["id"]: one for one in said["links"]}
    # Signed out: each link's pictures, as the gallery's card says them.
    assert (links["Pr0bePicB1"]["has_thumb"], links["Pr0bePicB1"]["has_image"]) == (True, True), links
    assert (links["Pr0bePicP1"]["has_thumb"], links["Pr0bePicP1"]["has_image"]) == (False, True), links
    assert (links["Pr0bePicN1"]["has_thumb"], links["Pr0bePicN1"]["has_image"]) == (False, False), links
    # Signed in: the house's picture, the one there or none.
    houses = said["houses"]
    assert houses["Pr0bePicB1"]["picture"].startswith("/m/Pr0bePicB1.webp?v="), houses
    assert houses["Pr0bePicP1"]["picture"] == "/m/Pr0bePicP1.png", houses
    assert houses["Pr0bePicN1"]["picture"] is None and houses["Pr0bePicN1"]["plot"] == 7, houses
    # Its link read once a house, by its id alone.
    assert len(said["asked"]) == 3 and all("select=has_image,has_thumb,updated_at" in one for one in said["asked"])
