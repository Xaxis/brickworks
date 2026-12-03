// Times put in order as the moments they are, never as text (timesort,
// 2026-12-03). Postgres writes a timestamptz that lands on a whole second
// with no fraction ("...:12+00:00") and one a moment later with one
// ("...:12.5+00:00"), and localeCompare ranks that "." below the "+": wave
// 12's suite saw the console list its later test mail second. Text compared
// by code units holds only while every time in a list has one format, and
// Postgres's microseconds, node's milliseconds and Supabase Auth's whole
// seconds ("...:12Z") do not share one.
//
// One file for the site and the server: api/_time_order.js passes it
// through in a checkout, and tools/package_api.sh puts it in that one's
// place in a deployment.

/// A time as microseconds since the epoch: Postgres keeps six places, which
/// Date.parse drops, and two moments in one millisecond are not a tie. A day
/// ("2026-12-03") or a month ("2026-12") is its first moment, UTC. None, or
/// not a time: -Infinity, before every time.
export function instant(stamp) {
  if (stamp === null || stamp === undefined || stamp === "") return -Infinity;
  const text = String(stamp);
  const fraction = /\.(\d+)/.exec(text)?.[1] || "";
  const whole = Date.parse(fraction ? text.replace(/\.\d+/, "") : text);
  return Number.isNaN(whole) ? -Infinity : whole * 1000 + Number(fraction.padEnd(6, "0").slice(0, 6));
}

/// [a] against [b] as moments: below 0 when [a] is the earlier, above 0 when
/// it is the later, 0 at the same microsecond. No time comes before any.
export function compareTimes(a, b) {
  const x = instant(a);
  const y = instant(b);
  return x < y ? -1 : x > y ? 1 : 0;
}

/// A sort's comparator by a time. [at] names it: a row's key, or a function
/// of the row. Oldest first, or newest first with { newest: true }. Rows at
/// the same moment by [tie] (a key or a function; numbers or text, rising),
/// else as they came, since a sort keeps the order of what it ranks equal.
export function byTime(at, { newest = false, tie = null } = {}) {
  const time = typeof at === "function" ? at : (row) => row?.[at];
  const key = tie === null ? null : typeof tie === "function" ? tie : (row) => row?.[tie];
  return (a, b) => (newest ? compareTimes(time(b), time(a)) : compareTimes(time(a), time(b)))
    || (key ? rising(key(a), key(b)) : 0);
}

const rising = (x, y) => (x < y ? -1 : x > y ? 1 : 0);
