// A Build together link's own page, at /together/<secret> (invitepage,
// 2026-12-09; web/together.html, docs/TOGETHER.md "The link's page").
//
// The page asks the relay what the link opens (api/together.js op=invite, by
// POST with the secret in its body, and the page's sign-in if it has one):
// the session's title, how many parts, the parts as the watch page draws
// them, and who invites, by the name a visitor may be shown or none ("a
// builder"). It draws the model in 3D (web/live3d.js, built from
// tools/viewer/live.js) and offers Join the build, which opens the studio on
// /app?together=<secret>: the studio asks a person signed out their name,
// and that is all joining takes (togetherguest, Main._together_guest_ask),
// or the door signs them in. A link nobody made, an ended session, a person
// the designer took out and a link the designer turned off are said in place
// of Join; the designer and somebody already in it are offered Back to the
// build.
//
// Every word goes on the page as text. window.brickworksInvite is what a
// check reads (tools/web/invite_flow.mjs): the state the page is in, what it
// was told, and whether the model was drawn.
import { call } from "/account.js";
import { appAt, counted, langAt, say } from "/card.js";
import { studioAhead } from "/studio-ahead.js";

const S = /\/together\/([A-Za-z0-9_-]{32})\/?$/.exec(location.pathname)?.[1] || "";
const API = "/api/together";
const $ = (id) => document.getElementById(id);

// drawn: the parts put in the 3D view; shapes: how many of their shapes are in.
const state = { s: Boolean(S), state: "loading", status: 0, title: "", by: "", parts: 0, you: "", drawn: 0, shapes: 0,
  errors: [] };
window.brickworksInvite = state;

/// An act the visit counter keeps (web/tally.js PAGE_ACTS): said before it
/// loaded, it is kept here until it does.
function acted(name) {
  (window.brickworksActs ||= []).push(name);
}

function tell(words) {
  $("invite-said").textContent = words;
}

/// The card in [kind]: its heading, the line under it, and which of Join
/// and the other way on show.
function card(kind, { title, line, join = "", other = null }) {
  state.state = kind;
  $("invite-card").dataset.state = kind;
  $("invite-title").textContent = title;
  const by = $("invite-by");
  by.replaceChildren();
  if (Array.isArray(line)) by.append(...line);
  else by.textContent = line;
  const go = $("invite-join");
  go.hidden = !join;
  if (join) {
    go.textContent = join;
    go.href = appAt(`together=${S}`);
  }
  const elsewhere = $("invite-other");
  elsewhere.hidden = !other;
  if (other) {
    elsewhere.textContent = other.words;
    elsewhere.href = other.href;
  }
  $("invite-how").hidden = kind !== "invited";
}

/// "{name} invites you…" with the name in bold, the sentence in the page's
/// language around it.
function invitedBy(name) {
  if (!name) return say("A builder invites you to build it with them, live.");
  const [before, after = ""] = say("{name} invites you to build it with them, live.").split("{name}");
  const who = document.createElement("b");
  who.textContent = name;
  return [before, who, after];
}

async function draw(answer) {
  const stage = $("invite-stage");
  stage.dataset.parts = String(answer.parts || 0);
  if (!answer.parts) {
    tell(say("Nothing on the baseplate yet: join, and put the first part down together."));
    return;
  }
  if (!Array.isArray(answer.bricks)) {
    tell(say("Too big to show here: join, and it opens in the studio."));
    return;
  }
  let made;
  try {
    made = await import("/live3d.js");
  } catch (trouble) {
    state.errors.push(String(trouble?.message || trouble));
    tell(say("This browser could not load the 3D view."));
    return;
  }
  if (!made.webglWorks()) {
    tell(say("This browser cannot draw in 3D."));
    return;
  }
  const view = new made.LiveView(stage, { root: answer.root || "", errors: state.errors,
    still: matchMedia("(prefers-reduced-motion: reduce)").matches, touchAction: () => "none",
    shaped: () => { state.shapes = view.loaded; } });
  try {
    view.start();
  } catch (trouble) {
    state.errors.push(String(trouble?.message || trouble));
    tell(say("This browser cannot draw in 3D."));
    return;
  }
  new ResizeObserver(() => view.size()).observe(stage);
  const bricks = new Map(answer.bricks.map((brick, n) => [`p${n}`, brick]));
  view.show(bricks, answer.meshes || {}, answer.colours || {});
  state.drawn = bricks.size;
  tell("");
}

async function open() {
  if (!S) {
    card("unknown", { title: say("This link opens no build"),
      line: say("Check that the whole link was copied, or ask whoever sent it for a new one."),
      other: { words: say("Open the studio"), href: appAt() } });
    tell("");
    return;
  }
  let got;
  try {
    got = await call(`${API}?op=invite`, { method: "POST", body: { s: S } });
  } catch {
    got = { status: 0, body: null };
  }
  state.status = got.status;
  if (got.status === 404) {
    card("unknown", { title: say("This link opens no build"),
      line: say("Check that the whole link was copied, or ask whoever sent it for a new one."),
      other: { words: say("Open the studio"), href: appAt() } });
    tell("");
    return;
  }
  if (got.status === 410) {
    card("ended", { title: say("This build has ended"),
      line: say("The designer ended the session, so its link opens nothing now. Ask them for a new one."),
      other: { words: say("See the gallery"), href: `${langAt()}/gallery` } });
    tell("");
    return;
  }
  if (got.status === 403) {
    card("removed", { title: say("This link no longer lets you in"),
      line: say("The designer took you out of this build."),
      other: { words: say("See the gallery"), href: `${langAt()}/gallery` } });
    tell("");
    return;
  }
  if (got.status !== 200 || !got.body) {
    // The studio may well open it: Join stays, and the page says it could not look.
    card("unread", { title: say("An invitation to build"),
      line: say("The build could not be shown just now. Join the build still opens it in the studio."),
      join: say("Join the build") });
    tell("");
    return;
  }
  const answer = got.body;
  state.title = String(answer.title || "");
  state.by = String(answer.by || "");
  state.parts = Number(answer.parts) || 0;
  state.you = String(answer.you || "");
  const title = state.title || say("An untitled build");
  document.title = `${title} · ${say("Build together")} · Brickworks`;
  $("invite-parts").textContent = counted(state.parts, "part", "parts");
  $("invite-facts").hidden = false;
  if (state.you === "owner") {
    card("owner", { title, line: say("It is your build. Send this page’s link to whoever you want to build it with."),
      join: say("Back to the build") });
  } else if (state.you === "in") {
    card("in", { title, line: say("You are in this build already."), join: say("Back to the build") });
  } else if (answer.off === true) {
    // The designer turned the link off (togetherguest): nobody new joins by it.
    state.off = true;
    card("off", { title, line: say("The designer turned this link off, so nobody new can join by it just now."),
      other: { words: say("See the gallery"), href: `${langAt()}/gallery` } });
  } else {
    card("invited", { title, line: invitedBy(state.by), join: say("Join the build") });
    acted("together.invite_open");
  }
  await draw(answer);
}

$("invite-join").addEventListener("click", () => {
  if (state.state === "invited") acted("together.invite_join");
});

// The studio fetched ahead as the visitor goes for Join the build (prestart's
// web/studio-ahead.js): an invitation is the strongest sign there is that they
// will go on, and a guest's first part is timed from the link (togetherguest).
studioAhead();

open().catch((trouble) => {
  state.errors.push(String(trouble?.message || trouble));
  state.state = "failed";
});
