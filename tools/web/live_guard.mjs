// No script here reaches the live site unless its command line says --live.
//
// brickworks.diy is production: its database is everyone's, and a check run
// against it makes accounts, models and mail there. On 2026-12-12 two runs
// made accounts on it without meaning to: the engine's probes fell back to it
// (src/net/deployment.gd, which now refuses any run but the person's app), and
// the flows here default to it (`args.url || "https://brickworks.diy/app"`).
// So every script that imports browser.mjs or session.mjs (every flow, check
// and probe that opens a browser or signs in) refuses it:
// - an argument naming it (--url=, --origin=, any value): refused at once,
//   exit 2, before anything is made;
// - node's own fetch of it: refused, the promise rejected;
// - every Chromium started with SOFTWARE (browser.mjs) resolves its hosts to
//   nothing, so a page, a redirect's hop or a default --url cannot reach it.
// Said once: "flow: the live site is refused; pass --live". The release's live
// checks pass --live (preview_checks.sh --live, from ship.sh and live_ab.sh).

/// Whether this run was told it may reach the live site.
export const LIVE = process.argv.includes("--live");

/// The live site's hosts: brickworks.diy and every name under it.
export const LIVE_HOSTS = ["brickworks.diy", "*.brickworks.diy"];
const HOST = /^(?:[^.]+\.)*brickworks\.diy\.?$/i;

/// Whether [address] is on the live site.
export function isLive(address) {
  try {
    return HOST.test(new URL(String(address)).hostname);
  } catch {
    return false;
  }
}

export const SAID = "flow: the live site is refused; pass --live";
let said = false;

/// The refusal of [address], said once a run; the Error to throw or reject with.
export function refusal(address) {
  const why = `${SAID} (asked ${String(address).slice(0, 120)})`;
  if (!said) {
    said = true;
    console.error(why);
  }
  return new Error(why);
}

/// Chromium's --host-resolver-rules for the live site's hosts, resolved to
/// nothing; none with --live.
export const LIVE_RULES = LIVE ? [] : LIVE_HOSTS.map((host) => `MAP ${host} ~NOTFOUND`);

if (!LIVE) {
  // Any address in any argument: --url=…, and --arm=live=… (start_abba) alike.
  for (const arg of process.argv.slice(2)) {
    const named = [...arg.matchAll(/https?:\/\/[^\s"',;]+/gi)].map((m) => m[0]).find(isLive);
    if (named) {
      refusal(named);
      process.exit(2);
    }
  }
  const fetched = globalThis.fetch;
  if (typeof fetched === "function" && !fetched.liveGuarded) {
    const guarded = function fetch(input, init) {
      const address = typeof input === "string" || input instanceof URL ? String(input) : input?.url;
      return isLive(address) ? Promise.reject(refusal(address)) : fetched(input, init);
    };
    guarded.liveGuarded = true;
    globalThis.fetch = guarded;
  }
}
