"""The shops relay (api/_shops.js, POST /api/collection?op=shops; buyparts,
12-10): a builder's own BrickLink calls, signed on their device, forwarded
and kept nowhere.

Run under node against the stand-in BrickLink (tools/web/shops_stand_in.mjs),
with the real fetch replaced by one that refuses any address but the
stand-in's, so nothing here can reach a real shop. The secret checks:

- a signed price-guide call comes back as BrickLink answered it, trimmed to
  the guide's summary (no price_detail), private and never cached;
- no host can be named: only a path, and only the price guide's; a path
  that leaves it (another host, "//", "@", "..", another endpoint) is
  refused before a byte is sent;
- every value's shape is checked at the edge: the header part by part, the
  calls' count, the body's size, the shop;
- nothing is logged, on any route, and no refusal repeats what was sent: no
  key, no header, no body in any line;
- nothing is stored: the relay imports no database, cache or file module.
"""

from __future__ import annotations

import json
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent

SIGN = r"""
import { createHmac, randomBytes } from 'node:crypto';
const enc = (t) => encodeURIComponent(t).replace(/[!'()*]/g, (c) => '%' + c.charCodeAt(0).toString(16).toUpperCase());
// What the app writes (src/collection/shop_prices.gd), here for the test.
function sign(path, keys) {
  const url = new URL('https://api.bricklink.com/api/store/v1' + path);
  const oauth = { oauth_consumer_key: keys.consumer_key, oauth_nonce: randomBytes(12).toString('hex'),
    oauth_signature_method: 'HMAC-SHA1', oauth_timestamp: String(Math.floor(Date.now() / 1000)),
    oauth_token: keys.token, oauth_version: '1.0' };
  const params = [...url.searchParams].map(([k, v]) => [enc(k), enc(v)])
    .concat(Object.entries(oauth).map(([k, v]) => [k, enc(v)]));
  params.sort((a, b) => (a[0] === b[0] ? (a[1] < b[1] ? -1 : 1) : a[0] < b[0] ? -1 : 1));
  const base = ['GET', enc(url.origin + url.pathname), enc(params.map(([k, v]) => k + '=' + v).join('&'))].join('&');
  const sig = createHmac('sha1', enc(keys.consumer_secret) + '&' + enc(keys.token_secret)).update(base).digest('base64');
  return 'OAuth realm="", oauth_consumer_key="' + keys.consumer_key + '", oauth_token="' + keys.token
    + '", oauth_signature_method="HMAC-SHA1", oauth_signature="' + enc(sig) + '", oauth_timestamp="'
    + oauth.oauth_timestamp + '", oauth_nonce="' + oauth.oauth_nonce + '", oauth_version="1.0"';
}
"""


def run(body: str) -> dict:
    """[body], an async function's body returning JSON, run in node with
    `shop` the stand-in, `K` its keys, `sign(path, keys)`, `relay`, `answer`
    (shopsAnswer through a fake response) and `logged`, every console line."""
    if shutil.which("node") is None:
        pytest.skip("no node")
    script = (
        SIGN
        + "import { shopsStandIn, KEYS as K } from './tools/web/shops_stand_in.mjs';"
        "import * as shops from './api/_shops.js';"
        "const logged = [];"
        "for (const name of ['log', 'error', 'warn', 'info', 'debug']) {"
        "  console[name] = (...said) => { logged.push(said.map(String).join(' ')); };"
        "}"
        "const shop = await shopsStandIn({ port: 0, latency: 5 });"
        "const realFetch = globalThis.fetch;"
        "const dialled = [];"
        "const fetcher = (url, init) => { dialled.push(String(url));"
        "  if (!String(url).startsWith(shop.url + '/')) throw new Error('not the stand-in');"
        "  return realFetch(url, init); };"
        "globalThis.fetch = (url) => { dialled.push('REAL ' + String(url)); throw new Error('no real fetch'); };"
        "const relay = (b) => shops.relay(b, { fetcher, origin: shop.url });"
        "async function answer(request) {"
        "  const out = { headers: {} };"
        "  const response = { setHeader(k, v) { out.headers[k.toLowerCase()] = v; return response; },"
        "    status(s) { out.status = s; return response; }, json(j) { out.json = j; return response; } };"
        "  await shops.shopsAnswer(request, response, { fetcher, origin: shop.url });"
        "  return out;"
        "}"
        "let out;"
        f"try {{ out = await (async () => {{ {body} }})(); }} finally {{ await shop.close(); }}"
        "process.stdout.write(JSON.stringify({ out, logged, dialled }) + '\\n');"
    )
    done = subprocess.run(["node", "--input-type=module", "-e", script], cwd=ROOT, capture_output=True, text=True,
                          timeout=90)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


PATH = "/items/PART/3001/price?color_id=11&currency_code=USD&guide_type=sold&new_or_used=N"


def test_a_signed_call_comes_back_as_the_guide_trimmed_private_and_never_logged() -> None:
    got = run(f"return await answer({{ method: 'POST', headers: {{}}, body: JSON.stringify({{ shop: 'bricklink',"
              f"  calls: [{{ path: '{PATH}', auth: sign('{PATH}', K) }},"
              f"          {{ path: '{PATH.replace('3001', '3004')}', auth: sign('{PATH.replace('3001', '3004')}', K) }}] }}) }});")
    out = got["out"]
    assert out["status"] == 200, out
    assert out["headers"]["cache-control"] == "private, no-store"
    first = out["json"]["answers"][0]
    assert first["status"] == 200 and first["body"]["meta"]["code"] == 200, first
    data = first["body"]["data"]
    assert data["item"] == {"no": "3001", "type": "PART"} and data["currency_code"] == "USD"
    assert re.fullmatch(r"\d+\.\d{4}", data["qty_avg_price"]), data
    # The summary only: each sale's line stays with BrickLink.
    assert "price_detail" not in data
    assert out["json"]["answers"][1]["body"]["data"]["item"]["no"] == "3004"
    assert got["logged"] == []
    assert all(url.startswith("http://127.0.0.1:") for url in got["dialled"]), got["dialled"]


def test_a_call_signed_wrongly_is_bricklinks_refusal_not_ours() -> None:
    got = run(f"const k = {{ ...K, token_secret: 'WRONG000000000000000000000000000' }};"
              f"return await relay({{ shop: 'bricklink', calls: [{{ path: '{PATH}', auth: sign('{PATH}', k) }}] }});")
    first = got["out"]["answers"][0]
    assert first["status"] == 401 and first["body"]["meta"]["message"] == "BAD_OAUTH_REQUEST", first


@pytest.mark.parametrize("path", [
    "https://evil.test/items/PART/3001/price?color_id=11&currency_code=USD&guide_type=sold&new_or_used=N",
    "//evil.test/items/PART/3001/price?color_id=11&currency_code=USD&guide_type=sold&new_or_used=N",
    "@evil.test/items/PART/3001/price?color_id=11&currency_code=USD&guide_type=sold&new_or_used=N",
    "/items/PART/../../orders/price?color_id=11&currency_code=USD&guide_type=sold&new_or_used=N",
    "/items/PART/3001/price?color_id=11&currency_code=USD&guide_type=sold&new_or_used=N&x=@evil.test",
    "/orders?direction=in",
    "/items/PART/3001",
    "/items/PART/30%2F01/price?color_id=11&currency_code=USD&guide_type=sold&new_or_used=N",
    "/items/PART/3001/price?color_id=11&currency_code=USD&guide_type=sold&new_or_used=N#x",
])
def test_no_host_and_no_other_path_can_be_named(path: str) -> None:
    got = run(f"return await answer({{ method: 'POST', headers: {{}}, body: {{ shop: 'bricklink',"
              f"  calls: [{{ path: {json.dumps(path)}, auth: sign('{PATH}', K) }}] }} }});")
    out = got["out"]
    assert out["status"] == 400 and "price guide" in out["json"]["error"], out
    assert got["dialled"] == [], got["dialled"]
    assert got["logged"] == []


def test_a_host_or_url_in_the_body_is_refused_before_anything_is_sent() -> None:
    got = run(f"const a = await answer({{ method: 'POST', headers: {{}}, body: {{ shop: 'bricklink', host: 'evil.test',"
              f"  calls: [{{ path: '{PATH}', auth: sign('{PATH}', K) }}] }} }});"
              f"const b = await answer({{ method: 'POST', headers: {{}}, body: {{ shop: 'bricklink',"
              f"  calls: [{{ path: '{PATH}', auth: sign('{PATH}', K), url: 'https://evil.test/' }}] }} }});"
              f"const c = await answer({{ method: 'POST', headers: {{}}, body: {{ shop: 'brickowl',"
              f"  calls: [{{ path: '{PATH}', auth: sign('{PATH}', K) }}] }} }});"
              f"return [a, b, c];")
    assert [o["status"] for o in got["out"]] == [400, 400, 400], got["out"]
    assert got["dialled"] == []


@pytest.mark.parametrize("auth", [
    "",
    "Bearer abc",
    # A part added, left out, or out of its place.
    "OAuth realm=\"\", oauth_consumer_key=\"C0FFEE0000STANDIN0000000000000001\", oauth_token=\"T0000000\", "
    "oauth_signature_method=\"HMAC-SHA1\", oauth_signature=\"abcdefghijklmnop%3D\", oauth_timestamp=\"1765400000\", "
    "oauth_nonce=\"abcdef012345\", oauth_version=\"1.0\", oauth_callback=\"https://evil.test\"",
    "OAuth realm=\"\", oauth_consumer_key=\"C0FFEE0000STANDIN0000000000000001\", oauth_token=\"T0000000\", "
    "oauth_signature_method=\"PLAINTEXT\", oauth_signature=\"abcdefghijklmnop%3D\", oauth_timestamp=\"1765400000\", "
    "oauth_nonce=\"abcdef012345\", oauth_version=\"1.0\"",
    # A secret sent where the signature goes (PLAINTEXT's shape: secret&secret).
    "OAuth realm=\"\", oauth_consumer_key=\"C0FFEE0000STANDIN0000000000000001\", oauth_token=\"T0000000\", "
    "oauth_signature_method=\"HMAC-SHA1\", oauth_signature=\"SECRET000000000000000000000002&SECRET4\", "
    "oauth_timestamp=\"1765400000\", oauth_nonce=\"abcdef012345\", oauth_version=\"1.0\"",
    "OAuth realm=\"\", oauth_consumer_key=\"C0FFEE\r\nX-Evil: 1\", oauth_token=\"T0000000\", "
    "oauth_signature_method=\"HMAC-SHA1\", oauth_signature=\"abcdefghijklmnop%3D\", oauth_timestamp=\"1765400000\", "
    "oauth_nonce=\"abcdef012345\", oauth_version=\"1.0\"",
])
def test_the_header_is_checked_part_by_part(auth: str) -> None:
    got = run(f"return await answer({{ method: 'POST', headers: {{}}, body: {{ shop: 'bricklink',"
              f"  calls: [{{ path: '{PATH}', auth: {json.dumps(auth)} }}] }} }});")
    out = got["out"]
    assert out["status"] == 400 and "signature" in out["json"]["error"], out
    assert got["dialled"] == []
    # What was sent is never said back.
    for piece in ["C0FFEE", "SECRET", "evil", "abcdefghijklmnop"]:
        assert piece not in json.dumps(out["json"]), out


def test_counts_sizes_and_methods_are_held_at_the_edge() -> None:
    got = run(f"const one = {{ path: '{PATH}', auth: sign('{PATH}', K) }};"
              "const many = await answer({ method: 'POST', headers: {}, body: { shop: 'bricklink',"
              "  calls: Array.from({ length: shops.CALLS + 1 }, () => one) } });"
              "const none = await answer({ method: 'POST', headers: {}, body: { shop: 'bricklink', calls: [] } });"
              "const big = await answer({ method: 'POST', headers: { 'content-length': String(shops.MOST_BYTES + 1) },"
              "  body: { shop: 'bricklink', calls: [one] } });"
              "const huge = await answer({ method: 'POST', headers: {}, body: 'x'.repeat(shops.MOST_BYTES + 1) });"
              "const get = await answer({ method: 'GET', headers: {}, query: { op: 'shops' } });"
              "const notJson = await answer({ method: 'POST', headers: {}, body: '{nope' });"
              "return [many, none, big, huge, get, notJson].map((o) => [o.status, o.json.error]);")
    assert [s for s, _ in got["out"]] == [400] * 6, got["out"]
    assert all(said.endswith(".") for _, said in got["out"]), got["out"]
    assert got["dialled"] == [] and got["logged"] == []


def test_a_shop_that_does_not_answer_is_said_as_no_answer_and_logs_nothing() -> None:
    got = run(f"const dead = (url) => {{ throw new Error('refused ' + url); }};"
              f"const out = await shops.relay({{ shop: 'bricklink', calls: [{{ path: '{PATH}', auth: sign('{PATH}', K) }}] }},"
              "  { fetcher: dead, origin: shop.url });"
              "return out;")
    assert got["out"]["answers"] == [{"status": 0, "body": None}]
    assert got["logged"] == []


def test_the_relay_stores_nothing_and_logs_nothing_by_its_imports_and_lines() -> None:
    text = (ROOT / "api" / "_shops.js").read_text()
    imports = re.findall(r"^import .*$", text, re.M)
    assert imports == [], imports
    code = "\n".join(line for line in text.splitlines() if not line.lstrip().startswith("//"))
    for word in ["console.", "process.env", "db(", "writeFile", "localStorage", "cache.set"]:
        assert word not in code, word


def test_the_route_comes_before_sign_in_and_is_the_relays() -> None:
    text = (ROOT / "api" / "collection.js").read_text()
    route = text.index('request.query?.op === "shops"')
    assert route < text.index("verify(bearer(request)")
    assert 'import { shopsAnswer } from "./_shops.js";' in text
