"""The account that holds the links made with no account is nobody (uxfixW).

Share signed out publishes an unlisted link owned by one account the API makes
(api/_unlisted.js linksOwner). The lead's rule: it is acceptable only if it can
never show up as a person. These hold, in node, against the code that ships:

1. it is made with the admin API, its address confirmed, flagged unlisted_links,
   with no password and no invitation, confirmation, magic-link or recovery mail
   asked; no sign-in code is ever made for its address (api/otp.js), and every
   sender of an account's mail takes it out of its list (mailable);
2. and 3. every list of people and count of accounts leaves it out: the console's
   one list of accounts (api/_console.js allUsers, which People, Find, the
   overview's counts, plans, connectors, challenges and Analytics read), the old
   report's (api/admin.js report) and a person's panel (person, userOf);
4. adoption is one statement (supabase/unlisted_links.sql unlisted_adopt), proven
   with concurrency in its dry run (tools/unlisted_links_try.sql), and op=adopt
   calls it rather than moving and marking apart.
"""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
pytestmark = pytest.mark.skipif(shutil.which("node") is None, reason="node is not installed")

CHECK = r"""
process.env.SUPABASE_URL = "https://stub.supabase.test";
process.env.SUPABASE_SECRET_KEY = "stub-secret";
process.env.SUPABASE_PUBLISHABLE_KEY = "stub-publishable";
process.env.RESEND_API_KEY = "re_stub";
delete process.env.UNLISTED_OWNER_EMAIL;
const asked = [];
const person = { id: "11111111-1111-4111-8111-111111111111", email: "ada@example.com", app_metadata: {} };
const links = { id: "22222222-2222-4222-8222-222222222222", email: "unlisted-links@brickworks.diy",
  app_metadata: { unlisted_links: true } };
let made = null;
globalThis.fetch = async (url, init = {}) => {
  const where = String(url);
  asked.push({ where, method: init.method || "GET", body: init.body ? String(init.body) : "" });
  const reply = (status, value) => new Response(JSON.stringify(value), { status, headers: { "content-type": "application/json" } });
  if (/\/auth\/v1\/admin\/users\?/.test(where)) return reply(200, { users: made ? [person, made] : [person] });
  if (/\/auth\/v1\/admin\/users$/.test(where) && init.method === "POST") {
    made = { ...links, ...JSON.parse(init.body) };
    return reply(200, made);
  }
  return reply(404, { message: "not here" });
};
const out = {};
const u = await import("./api/_unlisted.js");
const owner = await u.linksOwner();
const creates = asked.filter((one) => one.method === "POST" && /\/auth\/v1\/admin\/users$/.test(one.where));
out.created = creates.map((one) => JSON.parse(one.body));
out.mailAsked = asked.filter((one) => /invite|generate_link|magiclink|recover|\/otp|resend\.com/.test(one.where)).length;
out.owner = owner;
out.mailable = u.mailable(["ada@example.com", "unlisted-links@brickworks.diy", { email: " UNLISTED-LINKS@brickworks.diy " },
  { email: "bob@example.com" }]);
out.flag = [u.isLinksAccount(links), u.isLinksAccount(person), u.isLinksAccount({ app_metadata: { unlisted_links: "true" } })];

const c = await import("./api/_console.js");
out.allUsers = (await c.allUsers()).map((one) => one.email);

asked.length = 0;
const otp = (await import("./api/otp.js")).default;
const said = {};
const response = { headers: {}, setHeader(k, v) { this.headers[k] = v; return this; },
  status(n) { said.status = n; return this; }, json(v) { said.body = v; return this; }, end() { return this; } };
await otp({ method: "POST", query: {}, headers: {}, body: { email: "Unlisted-Links@brickworks.diy" }, socket: {} }, response);
out.otp = { status: said.status, error: said.body?.error, asked: asked.length };
console.log(JSON.stringify(out));
"""


def run() -> dict:
    done = subprocess.run(["node", "--input-type=module", "-e", CHECK], cwd=ROOT, capture_output=True, text=True,
                          timeout=120)
    assert done.returncode == 0, done.stderr[-2000:]
    return json.loads(done.stdout.strip().splitlines()[-1])


def test_the_links_account_is_made_confirmed_flagged_and_mailed_nothing():
    said = run()
    assert len(said["created"]) == 1
    body = said["created"][0]
    assert body["email"] == "unlisted-links@brickworks.diy"
    assert body["email_confirm"] is True
    assert body["app_metadata"] == {"unlisted_links": True}
    assert "password" not in body and "phone" not in body
    assert said["mailAsked"] == 0
    assert said["owner"]["test"] is False


def test_no_code_or_mail_ever_goes_to_its_address():
    said = run()
    assert said["otp"]["status"] == 422 and said["otp"]["error"] == "That address takes no email."
    assert said["otp"]["asked"] == 0, "the refusal came before any request (no account made, no mail sent)"
    assert said["mailable"] == ["ada@example.com", {"email": "bob@example.com"}]
    # Every sender of an account's mail takes it out of its list before it posts to Resend.
    for name in ("api/_announce.js", "api/_comments.js", "api/_beta.js", "api/_oc.js"):
        text = (ROOT / name).read_text(encoding="utf-8")
        assert "mailable(" in text, f"{name} sends an account's mail without mailable()"
    assert "isLinksAddress(email)" in (ROOT / "api/otp.js").read_text(encoding="utf-8")


def test_it_is_in_no_list_of_people_and_no_count_of_accounts():
    said = run()
    assert said["flag"] == [True, False, False], "only the server-set boolean flag marks it"
    assert said["allUsers"] == ["ada@example.com"]
    admin = (ROOT / "api/admin.js").read_text(encoding="utf-8")
    report = admin[admin.index("async function report("):]
    assert "filter((user) => !isLinksAccount(user))" in report.split("const emails")[0]
    console = (ROOT / "api/_console.js").read_text(encoding="utf-8")
    assert "isLinksAccount(user)) return null" in console
    people = (ROOT / "api/_console_people.js").read_text(encoding="utf-8")
    assert "!isLinksAccount(user)" in people


def test_adoption_is_one_statement():
    sql = (ROOT / "supabase/unlisted_links.sql").read_text(encoding="utf-8")
    body = sql[sql.index("create or replace function public.unlisted_adopt"):]
    assert "with marked as (" in body and "update public.unlisted_links" in body and "update public.shared_models" in body
    assert "grant execute on function public.unlisted_adopt(text, uuid, uuid) to service_role" in sql
    share = (ROOT / "api/share.js").read_text(encoding="utf-8")
    adopt = share[share.index("async function adoptUnlisted("):share.index("export async function takeUnlistedDown(")]
    assert 'db("rpc/unlisted_adopt"' in adopt
    assert "shared_models?id=in." not in adopt and "unlisted_links?model=in." not in adopt
