// The console's Launch section (admin.html #launch, launchboard, 2026-12-23;
// docs/ADMIN.md): how close Brickworks is to a full launch, each area's steps
// with their status, why each matters, its next step, an owner's steps with
// what to paste, how the status is known and as of when; and the owner's
// notes, choices and "I've done my part", which the lead reads
// (tools/launch_status.py). The board and every word on it come from
// /api/admin?op=launch (api/_launch.js's one list); this file only draws it.
//
// Everything is put on the page as text, never as markup.
import { $, adminJson, act, ago, dateOn, link, make, post, say, segmented, when } from "/admin-kit.js";

let board = null;
let showing = "all";

/// The board read again, and drawn.
export async function loadLaunch() {
  board = await adminJson({ op: "launch" });
  draw();
  return board;
}

segmented($("launch-filter"), (value) => {
  showing = value;
  sift();
});

$("launch-general").addEventListener("submit", async (event) => {
  event.preventDefault();
  const box = $("launch-general-note");
  const note = box.value.trim();
  if (!note) return say("launch-general-said", "Write the note first.", true);
  const button = event.submitter || $("launch-general").querySelector("button");
  button.disabled = true;
  const went = await keep({ item: "general", note }, "launch-general-said");
  button.disabled = false;
  if (went) box.value = "";
});

// What the last act on an item said, kept across the redraw that follows it.
let flash = null;

/// One note or choice kept, said at [where] (and in its item once drawn again), and the board read again.
async function keep(body, where) {
  const words = body.choice === "done" ? "Kept: the lead looks at it next."
    : body.choice ? "Your choice is kept: the lead reads it." : "Kept: the lead reads it.";
  const went = await post({ op: "launch_note" }, where, words, { body });
  if (went) {
    flash = { item: body.item, words };
    await loadLaunch().catch((trouble) => say("launch-live", trouble.message, true));
  }
  return went;
}

function draw() {
  const b = board;
  $("launch-done").textContent = String(b.done);
  $("launch-of").textContent = `of ${b.total} done`;
  $("launch-meter").max = b.total || 1;
  $("launch-meter").value = b.done;
  $("launch-n-all").textContent = String(b.total);
  $("launch-n-you").textContent = String(b.you);
  $("launch-n-open").textContent = String(b.total - b.done);
  const badge = $("nav-launch");
  badge.hidden = !b.you;
  badge.textContent = b.you ? String(b.you) : "";
  const parts = [`${b.you} waiting on you`, `${b.lead} in progress with the lead`, b.parked && `${b.parked} parked`,
    b.todo && `${b.todo} not started`, b.unknown && `${b.unknown} not known`].filter(Boolean);
  const live = b.live ? ` Live on brickworks.diy: ${b.live.tag} (${b.live.sha}), ${ago(b.live.live_at)}.` : "";
  say("launch-live", `${parts.join(", ")}.${live}${b.tests ? " The checks' own notes (?tests=1)." : ""}`);
  $("launch-not-ready").hidden = b.ready !== false;
  $("launch-general-notes").replaceChildren(...b.general.slice(0, 5).map(noteRow));
  $("launch-areas").replaceChildren(...b.areas.filter((area) => area.items.length).map((area) => {
    const done = area.items.filter((one) => one.state === "done").length;
    const head = make("div", "lead", make("h3", "", area.title), make("p", "note", `${done} of ${area.items.length} done`));
    return make("div", "part launch-area", head, make("ol", "launch-list", ...area.items.map(itemCard)));
  }));
  sift();
}

/// The items the filter shows.
function sift() {
  for (const card of document.querySelectorAll(".launch-item")) {
    const state = card.dataset.state;
    card.hidden = showing === "you" ? state !== "you" : showing === "open" ? state === "done" : false;
  }
  for (const area of document.querySelectorAll(".launch-area")) {
    area.hidden = ![...area.querySelectorAll(".launch-item")].some((card) => !card.hidden);
  }
}

function noteRow(one) {
  const chose = one.choice ? choiceWords(one.item, one.choice) : "";
  return make("li", "", make("small", "", `${when(one.at)} · ${one.by}`), chose ? make("b", "", chose) : null,
    chose && one.note ? make("br") : null, one.note || null);
}

function choiceWords(item, choice) {
  if (choice === "done") return "I've done my part.";
  const said = board.items.find((one) => one.id === item)?.choices.find((c) => c.id === choice)?.said;
  return said ? `Chose: ${said}.` : `Chose: ${choice}.`;
}

function itemCard(it) {
  const card = make("li", "launch-item");
  card.id = `launch-${it.id}`;
  card.dataset.state = it.state;
  const pill = make("span", `pill${it.pill ? ` ${it.pill}` : ""}`, it.said);
  card.append(make("header", "", make("h4", "", it.title), pill));
  card.append(make("p", "why", it.why));
  card.append(make("p", "next", make("b", "", "Next: "), it.next));
  const asOf = /^\d{4}-\d{2}-\d{2}$/.test(String(it.at || "")) ? dateOn(it.at) : when(it.at);
  card.append(make("p", "how", `Known from ${it.how}${it.at ? `, as of ${asOf}` : ""}.`));

  // The owner's steps, open while they wait on the owner.
  if (it.steps.length || it.values.length || it.links.length) {
    const steps = make("details", "");
    steps.open = it.state === "you";
    steps.append(make("summary", "cta ghost small", it.owner ? "Your steps" : "Where it is done"));
    if (it.steps.length) {
      steps.append(make("ol", "launch-steps", ...it.steps.map((step) => make("li", "", step.said,
        step.href ? make("span", "", " ", link(step.href, step.href.startsWith("#") ? "Open it here" : new URL(step.href).host, ""))
          : null))));
    }
    if (it.values.length) {
      const facts = make("dl", "facts");
      for (const one of it.values) {
        const literal = /^https?:\/\//.test(one.value);
        const copied = literal ? one.value : one.name;
        const copy = act("Copy", async () => {
          await navigator.clipboard?.writeText(copied).catch(() => null);
          copy.textContent = "Copied";
          setTimeout(() => { copy.textContent = "Copy"; }, 1500);
          return false;
        }, "cta ghost small");
        copy.setAttribute("aria-label", `Copy ${copied}`);
        facts.append(make("dt", "", make("code", "", one.name)), make("dd", "", make(literal ? "code" : "span", "", one.value), copy));
      }
      steps.append(facts);
    }
    if (it.links.length) steps.append(make("p", "note", ...it.links.flatMap((one, at) => [at ? " · " : "", link(one.href, one.said)])));
    card.append(steps);
  }

  // The owner's word: a choice, and "I've done my part".
  const said = make("span", "note", "");
  said.setAttribute("role", "status");
  const row = make("div", "acts-row");
  if (it.choices.length) {
    const group = make("div", "pills");
    group.setAttribute("role", "group");
    group.setAttribute("aria-label", `Your call: ${it.title}`);
    for (const choice of it.choices) {
      const button = make("button", "pill", choice.said);
      button.type = "button";
      button.setAttribute("aria-pressed", String(it.chose === choice.id));
      button.addEventListener("click", async () => {
        if (it.chose === choice.id) return;
        button.disabled = true;
        if (!(await keep({ item: it.id, choice: choice.id }, said))) button.disabled = false;
      });
      group.append(button);
    }
    row.append(group);
  }
  // Once said, not asked again while the lead looks (it comes back if the step waits on the owner again).
  if (it.owner && it.state !== "done" && !(it.done_at && it.state !== "you")) {
    row.append(act("I've done my part", () => keep({ item: it.id, choice: "done" }, said), "cta small"));
  }
  if (row.childElementCount) card.append(row);
  card.append(said);
  if (flash?.item === it.id) say(said, flash.words);

  // A note on this step, and the ones kept.
  const write = make("details", "");
  write.append(make("summary", "cta ghost small", it.notes.length ? `Notes (${it.notes.length})` : "Add a note"));
  const form = make("form", "console-form");
  const box = make("textarea", "");
  // No maxLength: a paste past 4,000 characters is refused in words by the server, never cut short unseen.
  box.rows = 2;
  box.setAttribute("aria-label", `A note to the lead on ${it.title}`);
  const sent = make("span", "note", "");
  sent.setAttribute("role", "status");
  const send = make("button", "cta small", "Send to the lead");
  send.type = "submit";
  form.append(box, make("div", "row", send, sent));
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    if (!box.value.trim()) return say(sent, "Write the note first.", true);
    send.disabled = true;
    if (await keep({ item: it.id, note: box.value.trim() }, sent)) box.value = "";
    send.disabled = false;
  });
  write.append(form);
  card.append(write);
  if (it.notes.length) card.append(make("ul", "launch-notes", ...it.notes.slice(0, 3).map(noteRow)));
  return card;
}
