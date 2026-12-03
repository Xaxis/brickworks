// Planted for tests/test_time_order.py: the four shapes of a time ordered as
// text that its sweep must name, and orders it must leave alone. Never run.
export function plants(rows, like, day) {
  // Named: times as text.
  rows.sort((a, b) => String(b.at).localeCompare(String(a.at)));
  rows.sort((a, b) => b.month.localeCompare(a.month));
  const newest = rows.map((one) => one.seen_at).sort().pop();
  if (like.liked_at > day.last_at) day.last_at = like.liked_at;
  // Left alone: text that is not a time, and times compared as times.
  rows.sort((a, b) => a.currency.localeCompare(b.currency));
  rows.sort((a, b) => Date.parse(b.at) - Date.parse(a.at));
  return [newest, Date.now() - like.at < 1000];
}
