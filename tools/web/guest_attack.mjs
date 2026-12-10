// The attacks on joining a Build together session with a name alone
// (togetherguest, 2026-12-10), over real HTTP against a local relay that
// holds the session's tables (tests/test_together_guest.py runs the same
// handler in-process; this proves the relay's own wire and headers):
//
//   set -a; . ./.env; set +a
//   node tools/web/relay_server.mjs 15770 \
//     --hold=together_sessions,together_ops,together_people,together_snapshot_parts,together_guests &
//   node tools/web/guest_attack.mjs --url=http://127.0.0.1:15770
//
//   F  a forged pass, a pass from another session, a pass sent as a sign-in
//   C  a guest's chat line, a pinned comment, a comment taken back, a
//      model's name that is a web address
//   O  a guest's pass for what only the owner or an account may do: start,
//      end, remove, the link, watchers, a seat
//   R  past the rate limits: the 11th join by one link in ten minutes, the
//      9th guest in a session at once, the 21st from one address
//   X  a guest taken out comes back: by their pass, from the same device,
//      from the same address, and the link turned off for everybody new
//
// One throwaway owner at Resend's test address, deleted at the end; a
// local relay only, never a deployment. Exit 1 on any failure.
import { deleteAccount, mintSession } from "./session.mjs";
import { randomBytes } from "node:crypto";

const args = Object.fromEntries(process.argv.slice(2).map((a) => {
  const [k, ...rest] = a.replace(/^--/, "").split("=");
  return [k, rest.join("=") || true];
}));
const site = String(args.url || "http://127.0.0.1:15770").replace(/\/+$/, "");
if (!/^http:\/\/(127\.0\.0\.1|localhost):\d+$/.test(site)) {
  console.error("guest_attack: a local relay only");
  process.exit(2);
}
const owner = `delivered+bw-guestattack-${randomBytes(4).toString("hex")}@resend.dev`;
let failed = 0;
const check = (what, ok, more = "") => {
  console.log(`  ${ok ? "ok  " : "FAIL"}  ${what}${more ? `  (${more})` : ""}`);
  if (!ok) failed += 1;
};
async function api(op, body, { token = "", pass = "", from = "" } = {}) {
  const headers = { "content-type": "application/json" };
  if (token) headers.authorization = `Bearer ${token}`;
  if (pass) headers.authorization = `Guest ${pass}`;
  if (from) headers["x-forwarded-for"] = from;
  const reply = await fetch(`${site}/api/together?op=${op}`, { method: "POST", headers, body: JSON.stringify(body) });
  const text = await reply.text();
  let value = {};
  try { value = JSON.parse(text.trim().split("\n").at(-1)); } catch {}
  return { status: reply.status, value };
}
const brick = (part = "3001", y = -24) => [part, 4, [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, y, 0], "", "", 0];

try {
  const { access_token: token } = await mintSession(owner);
  const start = async () => (await api("start", { title: "Attack", snapshot: { text: "0 Attack\r\n", lift: 0,
    bricks: [["own00001.1", "3001", 4, [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0], "", "", 0]], meta: {} } }, { token })).value.s;
  const s = await start();
  const robin = await api("guest_join", { s, name: "Robin", device: "attackdev01" }, { from: "203.0.113.50" });
  const { pass, client } = robin.value.guest || {};
  check("a guest joins with a name alone", robin.status === 200 && Boolean(pass) && /^g[0-9a-f]{15}$/.test(client || ""));
  const put = await api("send", { s, client, ops: [{ cid: 0, changes: { [`${client}.0`]: brick() } }] }, { pass });
  check("...and puts a part down", put.status === 200, String(put.status));

  console.log("\nF. forged and borrowed passes");
  const other = await start();
  for (const [what, got] of [
    ["a forged pass", await api("poll", { s, after: 0, seen: "" }, { pass: "F".repeat(32) })],
    ["a pass from another session", await api("poll", { s: other, after: 0, seen: "" }, { pass })],
    ["a pass sent as a sign-in", await api("poll", { s, after: 0, seen: "" }, { token: pass })],
    ["a forged pass sending a part", await api("send", { s, client, ops: [{ cid: 1, changes: { [`${client}.1`]: brick() } }] },
      { pass: "F".repeat(32) })],
  ]) check(`${what}: refused (${got.status})`, got.status === 401, got.value.error);

  console.log("\nC. words from a guest");
  for (const [what, changes, status] of [
    ["a chat line", { "~chat": "hello" }, 403],
    ["a pinned comment", { "~pin:abc": JSON.stringify({ id: "abc", text: "hi" }) }, 403],
    ["a comment taken back", { "~pin:abc": "" }, 403],
    ["a model's name that is a web address", { "~title": "bricks.com" }, 422],
  ]) {
    const got = await api("send", { s, client, ops: [{ cid: 2, changes }] }, { pass });
    check(`${what}: refused (${got.status})`, got.status === status, got.value.error);
  }
  const chat = await api("send", { s, client: "ownclient1", ops: [{ cid: 0, changes: { "~chat": "Welcome" } }] }, { token });
  const heard = await api("poll", { s, after: 0, seen: "" }, { pass });
  check("the owner's chat line never reaches a guest", chat.status === 200 && heard.status === 200
    && !JSON.stringify(heard.value.ops || []).includes("Welcome") && /Chat opens/.test(heard.value.chat || ""));
  check("...and no email reaches a guest", !JSON.stringify(heard.value).includes("@"));

  console.log("\nO. what a guest's pass never does");
  for (const [op, body] of [["start", { title: "x", snapshot: { text: "", bricks: [] } }], ["end", { s }],
    ["remove", { s, who: "00000000" }], ["link", { s, off: true }], ["watch_open", { s }], ["seat", { s, who: "00000000" }],
    ["upload", { s, n: 0, text: "x" }]]) {
    const got = await api(op, body, { pass });
    check(`${op}: refused (${got.status})`, got.status === 403, got.value.error);
  }

  console.log("\nR. past the rate limits");
  const busy = await start();
  const statuses = [];
  for (let n = 0; n < 11; n += 1) {
    const got = await api("guest_join", { s: busy, name: `Visitor ${n + 1}` }, { from: `198.51.100.${n + 1}` });
    statuses.push(got.status);
    if (got.status === 200) await api("leave", { s: busy }, { pass: got.value.guest.pass });
  }
  check(`the 11th join by one link in ten minutes is refused (${statuses.join(",")})`,
    statuses.slice(0, 10).every((one) => one === 200) && statuses[10] === 429);
  const crowded = await start();
  const here = [];
  for (let n = 0; n < 9; n += 1) here.push((await api("guest_join", { s: crowded, name: `Friend ${n + 1}` }, { from: `192.0.2.${n + 1}` })).status);
  check(`the 9th guest in a session at once is refused (${here.join(",")})`,
    here.slice(0, 8).every((one) => one === 200) && here[8] === 409);
  const fromOne = [];
  for (let round = 0; round < 3; round += 1) {
    const room = await start();
    for (let n = 0; n < 7 && fromOne.length < 21; n += 1) {
      const got = await api("guest_join", { s: room, name: `Pupil ${fromOne.length + 1}` }, { from: "203.0.113.99" });
      fromOne.push(got.status);
      if (got.status === 200) await api("leave", { s: room }, { pass: got.value.guest.pass });
    }
  }
  check(`the 21st join from one address is refused (${fromOne.length} tried: ${fromOne.slice(-2).join(",")})`,
    fromOne.slice(0, 20).every((one) => one === 200) && fromOne[20] === 429);

  console.log("\nX. a guest taken out, and the link off");
  const ownerSees = await api("join", { s }, { token });
  const who = (ownerSees.value.people || []).find((one) => one.guest && one.name === "Robin")?.who || "";
  const removed = await api("remove", { s, who }, { token });
  check("the owner takes Robin out", removed.status === 200, String(removed.status));
  for (const [what, got] of [
    ["Robin's pass", await api("poll", { s, after: 0, seen: "" }, { pass })],
    ["Robin from the same device, a new address", await api("guest_join", { s, name: "Robin", device: "attackdev01" }, { from: "198.18.0.1" })],
    ["Robin from the same address, a new device", await api("guest_join", { s, name: "Robbie", device: "attackdev02" }, { from: "203.0.113.50" })],
  ]) check(`${what}: refused (${got.status})`, got.status === 403 && /taken you out/.test(got.value.error || ""), got.value.error);
  const kept = await api("join", { s }, { token });
  check("Robin's part stays in the model until the owner takes it away", kept.status === 200);
  const off = await api("link", { s, off: true }, { token });
  const shut = await api("guest_join", { s, name: "Lee" }, { from: "198.18.0.2" });
  check(`the link off: a stranger refused (${shut.status})`, off.status === 200 && shut.status === 403, shut.value.error);
  await api("link", { s, off: false }, { token });
  const open = await api("guest_join", { s, name: "Lee" }, { from: "198.18.0.2" });
  check(`...on again: let in (${open.status})`, open.status === 200);
} catch (trouble) {
  failed += 1;
  console.log(`  FAIL  ${String(trouble.stack || trouble).split("\n").slice(0, 3).join(" | ")}`);
} finally {
  await deleteAccount(owner).catch(() => {});
}
console.log(failed ? `\n${failed} FAILED` : "\nall passed");
process.exit(failed ? 1 : 0);
