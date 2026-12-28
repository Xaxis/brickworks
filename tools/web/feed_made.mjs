// What a feed post must say of how its model was made and what it does
// (web/home-feed.js madeHtml), from the model's own fields as the feed's
// reply gives them (api/_directory.js cardOf), so tools/web/homefeed_check.mjs
// judges a post against its model rather than against a guess of it.
//
// A pill each, by its data-made:
//   assistant | brickify  how it was made, only where its owner chose to say
//                         (made_with_shown): its made_with, else its tags
//   moves                 its own motions or its kinds of moves
//   steps                 more than one step, where nothing moves
// A model built by hand, of one step, with nothing that moves, owes none:
// the feed's newest real build was such a one (3bsgsHe5Du, rel-m541), and
// a check that wanted a pill on every post failed on it.

const ASSISTANT_TAGS = ["ai-designed", "brickify"];

const named = (list) => (Array.isArray(list) ? list.filter((one) => typeof one === "string" && one) : []);

/// The data-made values [model]'s post owes, in the order a post draws them.
export function madeOwed(model) {
  const owed = [];
  if (model?.made_with_shown === true) {
    const tags = named(model.tags);
    if (model.made_with === "assistant" || model.made_with === "brickify") owed.push(model.made_with);
    else if (model.made_with !== "hand" && tags.some((tag) => ASSISTANT_TAGS.includes(tag))) {
      owed.push(tags.includes("brickify") && !tags.includes("ai-designed") ? "brickify" : "assistant");
    }
  }
  if (named(model?.motions).length || named(model?.moves).length) owed.push("moves");
  else if (Number(model?.steps) > 1) owed.push("steps");
  return owed;
}

/// Whether the pills a post drew ([drawn], their data-made) are what
/// [model] owes, and what to say of it.
export function madeVerdict(model, drawn) {
  if (!model) return { ok: false, said: "its model in no feed reply" };
  const owed = madeOwed(model);
  const got = Array.isArray(drawn) ? drawn : [];
  const ok = owed.length === got.length && owed.every((one, at) => got[at] === one);
  return { ok, said: `made ${got.join(" ") || "none"}, its model owes ${owed.join(" ") || "none"}` };
}
