// The host's desk (hostdesk, 2026-12-13; docs/ADMIN.md): /admin#people/firsts,
// every newcomer's first public act, oldest waiting first, each with its
// clock and a reply box. A reply to a newcomer's first post raised the
// chance they post again from 44% to 56% (Joyce & Kraut 2006), so each is
// meant to be answered by a person within a day.
//
// The reply goes from the owner's own session in this browser through the
// site's own API, as any of their replies does (web/composer.js, the one
// composer): a reply under a comment, a post in a Talk thread answering
// theirs, a comment on their model or entry, or on the photo's model naming
// them; so its maker hears of it in their Notifications. Nothing here
// posts as anybody else, and the console's server never posts at all.
// Answered is read back from the site (api/_console_firsts.js): the queue
// is read again once a reply has gone. Mark answered is for one answered
// elsewhere, kept in the audit.
//
// Everything is put on the page as text, never as markup.
import { call } from "/account.js";
import { makeComposer, wireComposer } from "/composer.js";
import { $, TESTS, act, adminJson, ago, link, make, post, say, when } from "/admin-kit.js";

const KIND = { comment: "First comment", talk: "First Talk post", model: "First model", entry: "First challenge entry",
  photo: "First photo of a build" };
const BOARD = { show: "Show and tell", help: "Help", ideas: "Ideas", challenges: "Challenges", news: "News" };

/// How long, in words: "40 minutes", "3 hours", "2 days".
function span(hours) {
  if (!Number.isFinite(hours)) return "—";
  if (hours < 1) return `${Math.max(1, Math.round(hours * 60))} minutes`;
  if (hours < 48) return `${Math.round(hours)} ${Math.round(hours) === 1 ? "hour" : "hours"}`;
  return `${Math.round(hours / 24)} days`;
}

/// Where [one] is, said as a person reads it, linked to it in place.
function whereOf(one) {
  const at = one.place ? link(one.place, "") : make("span");
  if (one.place) at.target = "_blank";
  if (one.kind === "talk") {
    at.textContent = one.title || "a thread";
    return make("span", "", one.flag ? "started " : "in ", at, one.board ? ` (${BOARD[one.board] || one.board})` : "");
  }
  at.textContent = one.model_name || "a model";
  if (one.kind === "comment") return make("span", "", one.flag ? "a reply on " : "on ", at);
  if (one.kind === "entry") return make("span", "", at, one.words ? ` for ${one.words}` : "");
  if (one.kind === "photo") return make("span", "", "of ", at);
  // Their house, on its plot in the village (api/_console_firsts.js; uxaudit13 #10).
  if (one.house) return make("span", "", at, ` (house no. ${one.house} in the village)`);
  return make("span", "", at, one.flag ? " (in the gallery)" : " (at its link)");
}

/// The clock: waiting, green under a day and late after; or answered, and in how long.
function clockOf(one, due) {
  if (one.answered === "mark") return make("span", "badge good", "Marked answered");
  if (one.answered_at) {
    const badge = make("span", one.late ? "badge late" : "badge good", `Answered in ${span(one.hours)}`);
    badge.title = when(one.answered_at);
    return badge;
  }
  const badge = make("span", one.late ? "badge late" : "badge good", one.late ? `Waiting ${span(one.hours)} · late`
    : `Waiting ${span(one.hours)}`);
  badge.title = `Answer within ${due} hours: ${when(one.at)}`;
  return badge;
}

/// The reply box under [item], posting [one]'s reply from this browser's
/// session; [again] reads the queue once it went.
function replyBox(item, one, again, opener) {
  const id = `first-${one.kind}-${String(one.ref).replace(/[^A-Za-z0-9]/g, "-")}`;
  const name = one.name || (one.handle ? `@${one.handle}` : "them");
  const form = makeComposer({ id: `${id}-reply`, label: `Your reply to ${name}`, placeholder: `Reply to ${name}`,
    post: "Reply" });
  form.classList.add("first-reply");
  item.append(form);
  const field = form.querySelector("textarea");
  if (one.reply.starts) field.value = one.reply.starts;
  const close = () => {
    form.remove();
    opener.setAttribute("aria-expanded", "false");
    opener.focus();
  };
  const tests = TESTS && one.kind === "talk" ? "&tests=1" : "";
  wireComposer(form, {
    most: one.reply.most,
    over: (n) => `At most ${one.reply.most.toLocaleString()} characters; that is ${n.toLocaleString()}.`,
    signIn: "Sign in again to reply.",
    close,
    send: async (text) => {
      const answer = await call(`/api/people?op=${one.reply.op}${tests}`, { method: "POST", body: { ...one.reply.body, body: text } })
        .catch(() => ({ status: 0, body: {} }));
      return answer.status === 201 ? { ok: true, made: answer.body } : { ok: false, error: answer.body?.error || "That did not go just now." };
    },
    pending: () => null,
    posted: () => {},
    failed: () => {},
    done: async () => {
      say("firsts-note", `Replied to ${name}. They will see it in their Notifications.`);
      await again();
    },
  });
  opener.setAttribute("aria-expanded", "true");
  field.focus();
  field.setSelectionRange(field.value.length, field.value.length);
}

/// One first, as a card of the queue.
function itemOf(one, due, again) {
  const item = make("li", "talk-queue-item first");
  item.dataset.kind = one.kind;
  item.dataset.ref = one.ref;
  item.dataset.answered = one.answered || "";
  const who = link(`#people/${one.account}`, one.name || (one.handle ? `@${one.handle}` : "someone without a profile"));
  const head = make("p", "talk-queue-head", make("b", "", one.house ? "First house" : KIND[one.kind] || one.kind), " · ", who,
    one.handle && one.name ? make("small", "faint", ` @${one.handle}`) : "", " · ", whereOf(one), " ", clockOf(one, due));
  const meta = make("p", "note faint first-meta", `${ago(one.at)}${one.joined ? `, joined ${ago(one.joined)}` : ""}`);
  meta.title = when(one.at);
  item.append(head, meta);
  if (one.words && one.kind !== "model" && one.kind !== "entry") item.append(make("p", "talk-queue-words", one.words));
  const acts = make("div", "row first-acts");
  if (one.reply && !one.answered_at) {
    const reply = act("Reply", async () => {
      if (item.querySelector(".first-reply")) return false;
      replyBox(item, one, again, reply);
      return false;
    }, "cta small");
    reply.setAttribute("aria-expanded", "false");
    acts.append(reply);
  }
  if (one.place) {
    const see = link(one.place, "See it in place", "cta ghost small");
    see.target = "_blank";
    acts.append(see);
  }
  if (one.answered !== "reply") {
    const marked = one.answered === "mark";
    acts.append(act(marked ? "Not answered" : "Mark answered", () => post({ op: "first_mark" }, "firsts-note",
      marked ? "Marked as waiting again." : "Marked answered.", { body: { kind: one.kind, ref: one.ref, on: !marked },
        after: () => again() }), "cta ghost small"));
  }
  item.append(acts);
  return item;
}

/// The queue, read and drawn; the tab's and the nav's count of the waiting.
export async function loadFirsts() {
  const read = await adminJson({ op: "firsts" });
  const list = $("firsts");
  list.replaceChildren();
  const again = () => loadFirsts().catch((trouble) => say("firsts-note", trouble.message, true));
  for (const one of read.firsts || []) list.append(itemOf(one, read.due_hours || 24, again));
  const waiting = read.waiting || 0;
  for (const id of ["tab-people-firsts", "nav-people"]) {
    const n = $(id);
    if (!n) continue;
    n.textContent = waiting ? String(waiting) : "";
    n.hidden = !waiting;
  }
  $("firsts-none").hidden = !read.ready || (read.firsts || []).length > 0;
  say("firsts-said", !read.ready ? read.said
    : `${TESTS ? "The checks' own accounts (?tests=1). " : ""}${waiting ? `${waiting} waiting${read.late ? `, ${read.late} past a day` : ""}. ` : ""}`
      + "Each newcomer's first comment, Talk post, model, challenge entry and photo of a build in the last 60 days, the "
      + "oldest waiting first. Answer each within a day: your reply goes from your own account, where they will hear of it.",
  !read.ready);
  return read;
}
