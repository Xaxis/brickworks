## A fresh pair of eyes on a new design, once, at its first save.
##
## A session looks at its own build and keeps it: 44 of 45 bench sessions
## called view_model and 42 review_model, and the builds the judge then
## called "a flat tan box with pillars" and "stacked cylinders" were kept as
## they stood. Its review (review_model) is its own, made knowing everything
## it meant the model to be, so it sees what it meant. The bench's judge,
## shown the pictures and nothing else, says at once what reads as a generic
## box and what the subject is missing.
##
## So a new design's first whole save hands the session the design's three
## pictures as the bench takes them (DesignPick.pictures) and the judge's
## question: what makes it read as the subject at a glance, what reads as a
## generic box, and the three changes a set designer would make, the biggest
## first. It answers as a judge shown only the subject and the pictures,
## never what it meant the model to be, with TOOL before any other call goes
## ahead (not_yet), then makes them. It is shown no real set and told of
## none: what the subject needs is its own to say.
##
## A separate Claude Code session asked the same question did no better: on
## one path, one night, 23% against the real sets to the session's own 24%,
## and 49% head to head, for about 40 s a save and a second session
## (design328). So the eyes are the session's own, with Claude Code or without.
##
## Once a subject (Assistant.heard, fresh), whatever comes of it. Only a new
## design submitted from outside (the MCP port, the connector) onto a bare
## baseplate, the example a first visit opens on taken off first
## (Assistant.make_room), and never a chat about a selection. With no
## pictures, the save says what it said before, word for word.
##
## And once more, last (final_look): at the first whole save after the
## creative pass, the session is handed the model as it stands and what its
## first look asked, to say what landed, then done, or the one change it
## most needs. Later looks at the saves that followed the first lost head to
## head: they took the saves where next_review hands over the creative pass,
## and the pass ran in 21 of 44 sessions against 30 of 41 (design316). So
## this one comes only after the pass, and joins what the save says rather
## than standing in its place.
class_name FreshEyes
extends RefCounted

## The tool a session answers the fresh look with ([method definition]).
const TOOL := "fresh_eyes"

## While a look waits for its answer (not_yet, check_not_yet, final_not_yet),
## every call of the session it was asked of but the answer, a save and the
## calls that only say (SAYS_ONLY, below) is refused, the same words each
## time, until it answers; a call that only says is not counted. The answer
## always goes ahead, so it is never stuck. Another session's calls go ahead:
## it was not asked. Which session it holds is CommandSocket.asked_of's: the designer
## on the person's key and Build together's checks each their own.
##
## Bounded both ways: a look is let go of (unanswered) and the session's
## calls go ahead at whichever comes first, MOST_REFUSED refusals or
## WAITS_MINUTES from the ask. With no bound in time a chat that never came
## back held its name's calls for good, and a chat-less session's name is the
## next run's too (tfrev F4); with no bound in calls a provider model that
## never answers the look spent the person's own tokens on refusals for ten
## minutes, where pre261 let it build on after two (tfrev2 G2). A new chat's
## first call still begins a sitting that lets every chat's look go
## (Assistant.sitting_begun): as pre261 has it, left as it is.
const MOST_REFUSED := 2
const WAITS_MINUTES := 10
const WAITS_MS := WAITS_MINUTES * 60 * 1000

## The calls that go ahead while a look waits, as its answer and a save do:
## each answers in words and draws no picture of the model, and none changes
## it, so the look is still made from the pictures it handed over alone. A
## look's wait refused check_design, so showcase's builders' "check until
## clean" stopped at a gate nothing had said, and the boat's builder was
## refused a picture, then a check, then had the late answer thrown away
## (designfric, 2026-11-30).
const SAYS_ONLY: Array[String] = ["check_design", "look_at_model", "search_parts",
	"read_guide", "attachment_points", "weakest_joints", "parts_list", "measure",
	"show_technique", "how_real_sets_build_this", "search_gear_ratio", "plan_scale",
	"list_motions", "booklet_layout"]

## The answer's shape. What it reads as comes first, so the changes are made
## on what was seen.
const SCHEMA: Dictionary = {
	"type": "object",
	"properties": {
		"reads_as": {"type": "string", "description":
			"what it reads as at a glance, and what in it reads as the subject"},
		"generic": {"type": "string", "description":
			"what reads as a generic box, slab or stack rather than as the subject"},
		"changes": {"type": "array", "minItems": 3, "maxItems": 3,
			"items": {"type": "string"}, "description":
				"the three changes that would most make it read as the subject, the "
				+ "biggest first: where on the model, and what to build there"},
	},
	"required": ["reads_as", "generic", "changes"],
	"additionalProperties": false,
}

var assistant: Assistant
## Whether a design of this subject went down on a bare baseplate.
var fresh: bool = false
## Whether the eyes have been asked for this subject: then never again.
var asked: bool = false
## The look asked, {refused}, then answered, {refused, reads_as, generic,
## changes}, or let go of, {refused, unanswered}; {error} with no pictures.
## For the log and a probe.
var last: Dictionary = {}
var _shot: ModelShot = null


## A new subject begins (Assistant.heard, fresh): nothing of the last one's
## carries over.
func begin() -> void:
	fresh = false
	asked = false
	last = {}
	final = {}
	subject = {}
	check = {}
	_built_now = false


## A design from outside stands; [param bare] when nothing stood before it.
## Decided as it is submitted, not as the subject begins: a connector tab
## opens on the example car, which a design takes off (relay, design311).
func designed(bare: bool) -> void:
	fresh = fresh or bare
	_built_now = fresh


# -- what it is, said first, and checked once it stands -----------------------
#
# Sessions build a generic thing of the right family, not the one named: a
# long flatbed where the subject stands on big rear wheels behind a short
# nose, and once a set's one-word name spelled out in liftarms with no
# vehicle at all (design44's pictures). design17 asked for the features
# before the first brick and looked at them at the first whole review, and a
# session judged its build against its own memory of the thing; and in
# design44 the first save's look reached half the sessions, the rest ran out
# of time first. So what it is is said in the design call itself, ahead of
# its parts (SUBJECT, first in submit_design), and the first build that
# stands hands back the two views a person sees first with what was said, to
# be checked feature by feature (CHECK_TOOL) before anything else goes on.

## submit_design's "subject": what the model is, said before any part.
const SUBJECT: Dictionary = {
	"type": "object",
	"description": ("Say first what you are building, before any part: its kind, what it "
		+ "is in plain words, and the 3 to 5 things a person knows it by at a glance — its "
		+ "silhouette, its proportions, its stance, its signature parts — each with its size "
		+ "against the whole and where it stands. A name that is a word, or the name of a "
		+ "product, a place or a character, names a thing: build that thing as the brief's "
		+ "style would, never the letters of the name, unless the brief asks for lettering "
		+ "or a sign. Once it stands you are shown the two views a person sees first, to "
		+ "check that each one reads."),
	"properties": {
		"kind": {"type": "string", "enum": ["vehicle", "creature", "figure", "building",
			"machine", "scene", "object"], "description": "what kind of thing it is"},
		"is": {"type": "string", "description":
			"what it is in plain words, as a person would name it on sight"},
		"known_by": {"type": "array", "minItems": 3, "maxItems": 5,
			"items": {"type": "string"}, "description": ("what a person knows it by, "
				+ "each with its size against the whole and where it stands (\"the tower, "
				+ "four times as tall as it is wide, the lamp room on top\"; \"a long neck, a "
				+ "third of its height, rising at the front\")")},
	},
	"required": ["kind", "is", "known_by"],
	"additionalProperties": false,
}

## The tool a session answers the check with ([method check_definition]).
const CHECK_TOOL := "check_reads"

## The check's answer: what it reads as, then each feature said, then the
## fixes, so the fixes are made on what was seen.
const CHECK: Dictionary = {
	"type": "object",
	"properties": {
		"reads_as": {"type": "string", "description":
			"what someone told nothing would call it at a glance, in a few words"},
		"features": {"type": "array", "minItems": 1, "items": {
			"type": "object",
			"properties": {
				"feature": {"type": "string"},
				"reads": {"type": "boolean", "description":
					"true only when the two views show it, with its size, shape and place"},
				"seen": {"type": "string", "description": "what the views show of it"},
			},
			"required": ["feature", "reads", "seen"],
			"additionalProperties": false},
			"description": "each feature you said it is known by"},
		"fixes": {"type": "array", "items": {"type": "string"}, "description":
			("for each feature that does not read, and for reads_as when it is not what it "
			+ "is, the change that makes it read, the biggest first: where on the model and "
			+ "what to build there; empty when all of it reads")},
	},
	"required": ["reads_as", "features", "fixes"],
	"additionalProperties": false,
}

## What the design call said the model is: {kind, is, known_by}, {} when
## it said nothing; the latest said for this subject.
var subject: Dictionary = {}
## The check: {} until asked, once a subject. Then {refused} while it waits,
## its answer {refused, reads_as, features, fixes}, let go of {refused,
## unanswered}, or {tries, error} while no picture could be drawn.
var check: Dictionary = {}
## Whether the call that just ran stood a fresh design (designed), for
## after_build to take up once.
var _built_now: bool = false


## What a design call said the model is ([param said], submit_design's
## "subject"), kept when it says it whole; a call that says nothing keeps
## what was said before.
func said(given: Variant) -> void:
	var read: Dictionary = read_subject(given)
	if not read.is_empty():
		subject = read


## [param given] as {kind, is, known_by}, or {} when it does not say what
## the model is and at least one thing it is known by.
static func read_subject(given: Variant) -> Dictionary:
	if not given is Dictionary:
		return {}
	var found: Dictionary = given
	var known: Array[String] = []
	for one: Variant in (found.get("known_by") as Array if found.get("known_by") is Array else []):
		if not str(one).strip_edges().is_empty():
			known.append(str(one).strip_edges())
	var is_said: String = str(found.get("is", "")).strip_edges()
	if is_said.is_empty() or known.is_empty():
		return {}
	return {"kind": str(found.get("kind", "")).strip_edges(), "is": is_said,
		"known_by": known.slice(0, 5)}


## The features said, numbered, one a line.
static func listed(known: Array) -> String:
	var lines := PackedStringArray()
	for n: int in known.size():
		lines.append("  %d. %s" % [n + 1, known[n]])
	return "\n".join(lines)


## The calls that stand or change a design and may bring the check: its
## first is a design's first build; when no picture could be drawn then
## (the bench's GPU queue was long: design45's first sessions), the next of
## these tries again, up to MOST_TRIES in all.
const CHECKED_AFTER: Array[String] = ["submit_design", "edit_model"]
const MOST_TRIES := 3


## [param answer], a call's of CHECKED_AFTER, with the check after it when
## this call stood the subject's first design and it said what the model is
## (or a try before it drew no picture): its two views and the question,
## answered with CHECK_TOOL before anything else goes ahead (check_not_yet).
## The answer as it was otherwise, and with no picture. [param by] is the
## session that made the call, whose calls wait for the answer.
func after_build(answer: Variant, by: String = "") -> Variant:
	var now: bool = _built_now and check.is_empty()
	_built_now = false
	var tries: int = int(check.get("tries", 0))
	if not now and not (check.has("tries") and tries < MOST_TRIES):
		return answer
	if subject.is_empty() or assistant == null or not assistant._outside_standing \
			or not assistant._outside_designed or assistant.asked_about_selection():
		return answer
	check = {"asked": true}
	var views: Array = await _pictures(2)
	if views.is_empty():
		check = {"tries": tries + 1, "error": "no pictures"}
		print("check reads: no pictures (try %d of %d), nothing said" % [tries + 1, MOST_TRIES])
		return answer
	check = {"refused": 0, "by": by, "at": Time.get_ticks_msec()}
	print("check reads: asked of %s, with %d pictures" % [JSON.stringify(subject), views.size()])
	var content: Array = [{"type": "text", "text": check_opening(subject)}]
	for i: int in views.size():
		content.append({"type": "text", "text": "The %s:" % DesignPick.SAID[DesignPick.VIEWS[i]]})
		content.append(views[i])
	content.append({"type": "text", "text": CHECK_ASK % CHECK_TOOL})
	return Assistant._joined(str(answer), content)


static func check_opening(said_is: Dictionary) -> String:
	var kind: String = str(said_is.get("kind", ""))
	return ("Before any detail, check that it reads. You said it is %s%s, known by:\n%s\n\n"
		% [said_is["is"], " (a %s)" % kind if not kind.is_empty() else "",
			listed(said_is["known_by"])]
		+ "Below are the two views a person sees first, the corner and the front. Look at "
		+ "them as someone told nothing about it would: from the pictures alone, saying what "
		+ "they show, not what you meant each part to be. A feature reads when its outline, "
		+ "its size against the whole and its place show; not when it is missing, too small, "
		+ "too big, the wrong shape or hidden.")


const CHECK_ASK := ("Answer before any other call: %s, with reads_as (what someone told "
	+ "nothing would call it at a glance), features (each feature you said, with reads and "
	+ "what the views show of it) and fixes (for each that does not read, the change that "
	+ "makes it read, the biggest first: silhouette, proportions and stance before any "
	+ "detail). Then make them: submit_design again when the silhouette or the proportions "
	+ "are wrong, edit_model for the rest, then view_model to see that it reads.")


## Whether the check waits for its answer.
func check_waiting() -> bool:
	return check.has("refused") and not check.has("features") and not check.has("unanswered")


## What a call is told while the check waits, as not_yet is for the fresh
## look: "" when it goes ahead. The answer, a save, a call that only says
## (SAYS_ONLY) and another session's calls go ahead; [param by]'s every other
## call is refused until it answers or the check is let go of (_holds).
func check_not_yet(tool: String, by: String = "") -> String:
	if not check_waiting() or tool in [CHECK_TOOL, "save_model"] or tool in SAYS_ONLY \
			or not _holds(check, by, "check reads"):
		return ""
	check["refused"] = int(check["refused"]) + 1
	print("check reads: %s refused, the check unanswered" % tool)
	return ("Not yet: first answer the check the build asked for. Call %s with reads_as, "
		% CHECK_TOOL + "features (each feature you said: reads, and what the views show) and "
		+ "fixes, from the two views alone; then make the fixes.")


## Whether the look [param gate], waiting for its answer, holds the session
## [param by]'s calls: asked of it (another chat, connection or in-app
## caller is not held), refused fewer than MOST_REFUSED times and asked
## within WAITS_MS. One past either is let go of here, as unanswered, said in
## the log as [param what]'s.
static func _holds(gate: Dictionary, by: String, what: String) -> bool:
	if str(gate.get("by", "")) != by:
		return false
	var now: int = Time.get_ticks_msec()
	if not gate.has("at"):
		gate["at"] = now
	var refused: int = int(gate.get("refused", 0))
	if refused < MOST_REFUSED and now - int(gate["at"]) <= WAITS_MS:
		return true
	gate["unanswered"] = true
	print("%s: never answered (%d refused, %d s); let go, every call goes ahead"
		% [what, refused, (now - int(gate["at"])) / 1000])
	return false


## The check, answered with CHECK_TOOL: kept ([member check]); the fixes
## for what does not read are to be made now.
func check_answered(input: Dictionary) -> String:
	if not check_waiting() and not late(check, "features"):
		return "Nothing to answer: a new design's first build asks for this, once."
	var reads_as: String = str(input.get("reads_as", "")).strip_edges()
	var features: Array[Dictionary] = []
	var off: int = 0
	for one: Variant in (input.get("features") as Array if input.get("features") is Array else []):
		if one is Dictionary and not str((one as Dictionary).get("feature", "")).strip_edges().is_empty():
			var reads: bool = bool((one as Dictionary).get("reads", false))
			features.append({"feature": str(one["feature"]).strip_edges(), "reads": reads,
				"seen": str((one as Dictionary).get("seen", "")).strip_edges()})
			if not reads:
				off += 1
	var fixes: Array[String] = []
	for fix: Variant in (input.get("fixes") as Array if input.get("fixes") is Array else []):
		if not str(fix).strip_edges().is_empty():
			fixes.append(str(fix).strip_edges())
	if reads_as.is_empty() or features.is_empty():
		return ("Answer in full: reads_as, and features, each feature you said with reads and "
			+ "what the views show of it, then fixes.")
	if off > 0 and fixes.is_empty():
		return ("Answer in full: %d feature%s do%s not read, so fixes says the change for each, "
			% [off, "" if off == 1 else "s", "es" if off == 1 else ""]
			+ "the biggest first.")
	check = {"refused": check["refused"], "reads_as": reads_as, "features": features,
		"fixes": fixes}
	print("check reads: answered (%d refused, %d of %d off): %s" % [check["refused"], off,
		features.size(), JSON.stringify({"reads_as": reads_as, "fixes": fixes})])
	if fixes.is_empty():
		return "Then it reads as it stands: go on to review_model."
	return ("Now make them, the biggest first: submit_design again when one changes the "
		+ "silhouette or the proportions, edit_model for the rest, then view_model to see "
		+ "that each reads, then review_model.")


## CHECK_TOOL, as a session is served it; its annotations are
## CommandSocket.HINTS'.
static func check_definition() -> Dictionary:
	return {"name": CHECK_TOOL, "description": ("Answer the check a new design's first "
		+ "build asks for, from the two views it handed you alone: what the model reads as, "
		+ "whether each feature you said it is known by reads, and the fixes for those that "
		+ "do not. Only when a build asks."), "input_schema": CHECK}


## What a whole save of a new design says in place of its close looks, the
## first time only: the three pictures and the judge's question, framed as
## the judge is asked it, for the session to answer with TOOL; or "" (and
## the save says what it did). [param by] is the session that saved, whose
## calls wait for the answer.
func after_save(by: String = "") -> Variant:
	# Of a design only: parts placed for a person (Assistant.is_design) are not
	# looked at as a subject is.
	if asked or not fresh or assistant == null or assistant._busy \
			or not assistant._outside_standing or not assistant._outside_designed \
			or assistant.asked_about_selection():
		return ""
	asked = true
	var views: Array = await _pictures()
	if views.is_empty():
		last = {"error": "no pictures"}
		print("fresh eyes: no pictures, nothing said")
		return ""
	last = {"refused": 0, "by": by, "at": Time.get_ticks_msec()}
	print("fresh eyes: the session's own look asked, with %d pictures" % views.size())
	# Saved, as next_review would have marked it.
	assistant._outside_unsaved = false
	return [{"type": "text", "text": OWN_OPENING}] + shown(subject_of(assistant), views) \
		+ known_by_said(subject) + [{"type": "text", "text": OWN_ASK % TOOL}]


## Before the fresh look's ask, the features the design call said the
## subject is known by, to be checked in the corner and front views, the two
## a person sees first: [] when it said none, and the look is as it was.
static func known_by_said(said_is: Dictionary) -> Array:
	if said_is.is_empty():
		return []
	return [{"type": "text", "text": ("A person knows the subject by:\n%s\nIn reads_as, say "
		% listed(said_is["known_by"]) + "for each whether the corner view and the front view, "
		+ "the two a person sees first, show it; the first change goes to one that does not "
		+ "read.")}]


## The most of the brief the eyes are told, in characters: an idea of the
## owner's kind runs to 350, and was judged on the session's "taco food truck".
const SUBJECT_MOST := 2000


## The subject the eyes are told: the person's request in their own words,
## whole (Assistant.asked, or submit_design's brief from a connector chat).
## Else the brief the session was started on or its first design call named
## (Assistant.heard), else what it was submitted as. Told the session's
## "taco food truck" for a brief of a surfboard on its roof, the eyes said to
## take the surfboard off (ideas-2026-10-27-critic315).
static func subject_of(from: Assistant) -> String:
	for said: String in [from._their_words, from._words_passed, from._heard_fresh,
			from._named, from._heard]:
		if not said.strip_edges().is_empty():
			return said.strip_edges().left(SUBJECT_MOST)
	return "(not said)"


static func prompt(subject: String) -> String:
	return ("A LEGO® model was built to this brief: \"%s\"\n\n" % subject
		+ "Below are three pictures of it, all of the same model. You did not build it "
		+ "and know nothing of how it was made: look at it as a LEGO® set designer would "
		+ "on first sight, from the pictures alone. Picture quality says nothing.\n\n"
		+ "First, what it reads as at a glance, and what in it makes it read as the "
		+ "subject. Then what reads as a generic box, slab, block or stack rather than as "
		+ "the subject: its silhouette, its proportions, the shape of each mass, the "
		+ "features anyone would know the subject by, and its colours.\n\n"
		+ "Then the three changes that would most make it read as the subject at a "
		+ "glance, the biggest first. Each is one concrete change to how it is built, as a "
		+ "set designer would make it: which part of the model, and what to build there, "
		+ "said in bricks, plates, slopes, curves and studs (\"the top storey is as wide "
		+ "as the one under it: step it in one stud on each side\"). Changes to its shape "
		+ "and its features that the subject itself calls for: not more parts, more of "
		+ "what is there or a bigger model.\n\n"
		+ "Everything the brief asks for stays. Each thing it names, and what it says of "
		+ "it (its colour, where it is, what it is doing), is what the person wants: no "
		+ "change takes one away, covers it up or builds it as something else. Where one "
		+ "reads poorly, or stands in another's way, the change makes it read better as "
		+ "what the brief says it is.")


## What the eyes are shown: the question, then the pictures, each with what
## it is.
static func shown(subject: String, views: Array) -> Array:
	var content: Array = [{"type": "text", "text": prompt(subject)}]
	for i: int in views.size():
		content.append({"type": "text", "text": "The %s:" % DesignPick.SAID[DesignPick.VIEWS[i]]})
		content.append(views[i])
	return content


const OWN_OPENING := ("Not finished yet: now look at it with a fresh pair of eyes. A judge "
	+ "is shown only the subject and the three pictures below, never what you meant it to "
	+ "be or how it was made, and asked what follows. Answer as that judge: from the "
	+ "pictures alone, saying what they show, not what you meant each part to be.")

const OWN_ASK := ("Answer before any other call: %s, with reads_as (what it reads as at a "
	+ "glance), generic (what reads as a generic box, slab or stack) and changes (the three, "
	+ "the biggest first). Then make them: edit_model for each (submit_design again when one "
	+ "changes the whole shape), then view_model to see that it reads, then save_model. "
	+ "Where you are sure one is wrong for this subject, say why in a line and make the others.")


## Whether [param look] (check, last or final) was let go unanswered after
## MOST_REFUSED calls and still has no answer ([param answered_by], the key
## its answer keeps): an answer that comes late is kept as one in time is,
## and the final look it leads to still comes. "Nothing to answer" was said
## to the boat's builder's late answer and it was thrown away (designfric).
static func late(look: Dictionary, answered_by: String) -> bool:
	return look.has("unanswered") and not look.has(answered_by)


## Whether the fresh look waits for its answer.
func waiting() -> bool:
	return last.has("refused") and not last.has("changes") and not last.has("unanswered")


## What a call is told while the session's own look waits for its answer:
## "" when it goes ahead. The answer goes ahead, and so does a save, so
## what stands is never lost, a call that only says (SAYS_ONLY) and another
## session's calls; [param by]'s every other call is refused until it answers
## or the look is let go of (_holds).
func not_yet(tool: String, by: String = "") -> String:
	if not waiting() or tool in [TOOL, "save_model"] or tool in SAYS_ONLY \
			or not _holds(last, by, "fresh eyes: the session's own look"):
		return ""
	last["refused"] = int(last["refused"]) + 1
	print("fresh eyes: %s refused, the session's own look unanswered" % tool)
	return ("Not yet: first answer the fresh look the save asked for. Call %s with "
		% TOOL + "reads_as, generic and the three changes, from the save's three pictures "
		+ "alone, as the judge would; then make the changes.")


## The session's own look, answered with TOOL: kept as the eyes' answer is
## ([member last]), and the changes it named are to be made now.
func answered(input: Dictionary) -> String:
	if not waiting() and not late(last, "changes"):
		return "Nothing to answer: a new design's first save asks for this, once."
	var changes: Array[String] = []
	for change: Variant in (input.get("changes") as Array if input.get("changes") is Array else []):
		if not str(change).strip_edges().is_empty():
			changes.append(str(change).strip_edges())
	var reads_as: String = str(input.get("reads_as", "")).strip_edges()
	var generic: String = str(input.get("generic", "")).strip_edges()
	if reads_as.is_empty() or generic.is_empty() or changes.size() < 3:
		return ("Answer in full: reads_as, generic, and changes, the three changes, the "
			+ "biggest first.")
	last = {"refused": last["refused"], "reads_as": reads_as,
		"generic": generic, "changes": changes.slice(0, 3)}
	print("fresh eyes: the session's own look (%d refused): %s" % [last["refused"],
		JSON.stringify({"reads_as": reads_as, "generic": generic, "changes": last["changes"]})])
	return ("Now make them, the biggest first: edit_model for each (submit_design again when "
		+ "one changes the whole shape), then view_model to see that it reads, then "
		+ "save_model. Where you are sure one is wrong for this subject, say why in a line "
		+ "and make the others.")


## TOOL, as a session is served it; its annotations are CommandSocket.HINTS'.
static func definition() -> Dictionary:
	return {"name": TOOL, "description": ("Answer the fresh look a new design's first "
		+ "save asks for, from the three pictures it handed you alone: what the model "
		+ "reads as, what reads as a generic box, and the three changes that would most "
		+ "make it read as the subject. Only when a save asks."), "input_schema": SCHEMA}


## The design's pictures as the bench takes them, as content blocks, the
## first [param most] of DesignPick.VIEWS, or [] when they could not be
## taken.
func _pictures(most: int = 3) -> Array:
	if not ModelShot.possible():
		return []
	if _shot == null:
		_shot = ModelShot.new()
		_shot.library = assistant.library
		_shot.give_up_after = 60.0
		assistant.add_child(_shot)
	var images: Array[Image] = []
	if most >= DesignPick.VIEWS.size():
		images = await DesignPick.pictures(_shot, assistant.world, assistant.scenery,
			assistant.library)
		if images.size() < DesignPick.VIEWS.size():
			return []
	else:
		# The whole-model views alone, in DesignPick's order, given up at the
		# first one not drawn: on a box whose GPU queue is long each waits up
		# to LeasedShots.MOST_WAIT_S.
		for view: String in DesignPick.VIEWS.slice(0, most):
			var image: Image = await _shot.take(assistant.world, view, assistant.scenery, AABB())
			if image == null:
				return []
			images.append(image)
	var views: Array = []
	for image: Image in images.slice(0, most):
		views.append(await _shot.encode(image))
	return views


# -- the final look, after the creative pass ----------------------------------


## The tool a session answers the final look with ([method final_definition]).
const FINAL_TOOL := "fresh_eyes_final"

## The final look's answer: what landed of what the first look asked, so
## what is asked now is asked of what stands; then done, or the one change.
## One: told three again, relay sessions made one of them or none (design316).
const FINAL: Dictionary = {
	"type": "object",
	"properties": {
		"landed": {"type": "string", "description":
			"for each change the first look asked for: whether it shows in the pictures "
			+ "and whether it worked"},
		"reads_as": SCHEMA["properties"]["reads_as"],
		"generic": SCHEMA["properties"]["generic"],
		"done": {"type": "boolean", "description":
			"true only when it reads as the subject at a glance and nothing in it reads as "
			+ "a generic box, slab or stack; then no change"},
		"change": {"type": "string", "description":
			"the one change that would now most make it read as the subject: where on the "
			+ "model, and what to build there; empty when done"},
	},
	"required": ["landed", "reads_as", "generic", "done", "change"],
	"additionalProperties": false,
}

## The final look: {} until it is asked, once a subject. Then {refused}
## while it waits for the session's answer, its answer {refused, landed,
## reads_as, generic, done, change}, let go of {refused, unanswered}, or
## {error} with no pictures.
var final: Dictionary = {}


## A whole save's answer once the first look is past: next_review's, and
## after it the final look, when the save follows a completed creative pass
## (final_due). What next_review says comes first, the creative pass's line
## and any close look or reminder it hands, and is never left out. Not held
## back for them: of 44 browser-tab sessions (design317t), 30 ended at the
## save after the first look whatever it handed, a close look or the
## surface pass, and 24 of those at the save that said what the pass added.
## [param by] whose the save is (Builder.BY), else whoever is [member
## Builder.acting]: a feature's piece next_review lays is theirs.
func reviewed(by: Variant = null, asks: String = "") -> Variant:
	var actor: String = Builder.acting if by == null else str(by)
	# Whether the pass's result is said at this save (Assistant._creative_passed).
	var closing: bool = not assistant._outside_creative.is_empty()
	var more: Variant = await assistant.next_review(actor)
	if not final_due(closing):
		return more
	var look: Variant = await final_look(asks if not asks.is_empty() else actor)
	if look is String and (look as String).is_empty():
		return more
	if more is Array:
		return (more as Array) + (look as Array if look is Array
			else [{"type": "text", "text": str(look)}])
	return Assistant._joined(str(more), look)


## Whether this save's answer gets the final look: the first look was
## answered with its changes; the creative pass was handed and what it added
## said, at this save or before (and at this one not "nothing added", which
## asks for a touch and a save first); and it has not been asked for this
## subject.
func final_due(closing: bool) -> bool:
	if not final.is_empty() or not fresh or not last.has("changes") \
			or assistant._busy or not assistant._outside_standing \
			or assistant.asked_about_selection():
		return false
	if not assistant._outside_creative_handed or not assistant._outside_creative.is_empty():
		return false
	return not (closing and assistant._creative_record == "nothing added")


## The final look, as the first: the session is handed the pictures and the
## question to answer with FINAL_TOOL before anything else goes ahead
## (final_not_yet). "" when no picture could be taken: the save says what
## it would have. [param by] is the session that saved, whose calls wait.
func final_look(by: String = "") -> Variant:
	final = {"asked": true}
	var views: Array = await _pictures()
	if views.is_empty():
		final = {"error": "no pictures"}
		print("fresh eyes: final look, no pictures, nothing said")
		return ""
	final = {"refused": 0, "by": by, "at": Time.get_ticks_msec()}
	print("fresh eyes: final look, the session's own, asked after the creative pass "
		+ "(it came to: %s), with %d pictures" % [assistant._creative_record, views.size()])
	return [{"type": "text", "text": FINAL_OPENING}] \
		+ final_shown(subject_of(assistant), views, last["changes"]) \
		+ [{"type": "text", "text": FINAL_ASK % FINAL_TOOL}]


## The final look's question: the first's, of the model as it stands, told
## what the first look asked for, to say first what of it landed.
static func final_prompt(subject: String, asked: Array) -> String:
	var listed := PackedStringArray()
	for n: int in asked.size():
		listed.append("  %d. %s" % [n + 1, asked[n]])
	return ("A LEGO® model was built to this brief: \"%s\"\n\n" % subject
		+ "Below are three pictures of it, all of the same model. You did not build it "
		+ "and know nothing of how it was made: look at it as a LEGO® set designer would "
		+ "on first sight, from the pictures alone. Picture quality says nothing.\n\n"
		+ "A first look at an earlier build of it asked for these changes, the biggest "
		+ "first:\n%s\nIt has been changed since, and finished. " % "\n".join(listed)
		+ "First, for each of those changes, whether it shows in the pictures and whether "
		+ "it worked. Then what it reads as at a glance, and what in it makes it read as "
		+ "the subject. Then what still reads as a generic box, slab, block or stack rather "
		+ "than as the subject: its silhouette, its proportions, the shape of each mass, "
		+ "the features anyone would know the subject by, and its colours.\n\n"
		+ "If it reads as the subject at a glance with nothing generic left, say it is done "
		+ "and name no change. Otherwise the one change that would now most make it read "
		+ "as the subject at a glance: one of those that did not land, said again more "
		+ "plainly, or a new one. It is one concrete change to how it is built, as a set "
		+ "designer would make it: which part of the model, and what to build there, said "
		+ "in bricks, plates, slopes, curves and studs (\"the top storey is as wide as the "
		+ "one under it: step it in one stud on each side\"). A change to its shape or its "
		+ "features that the subject itself calls for: not more parts, more of what is "
		+ "there or a bigger model.\n\n"
		+ "Everything the brief asks for stays. Each thing it names, and what it says of "
		+ "it (its colour, where it is, what it is doing), is what the person wants: no "
		+ "change takes one away, covers it up or builds it as something else. Where one "
		+ "reads poorly, or stands in another's way, the change makes it read better as "
		+ "what the brief says it is.")


## What the final look shows: as the first (shown), its question
## final_prompt's.
static func final_shown(subject: String, views: Array, asked: Array) -> Array:
	var content: Array = shown(subject, views)
	content[0] = {"type": "text", "text": final_prompt(subject, asked)}
	return content


## The session's answer to its final look: {landed, reads_as, generic,
## done, change}, done when it said so (then no change), or {error} when it
## left out what it was asked.
static func _final_read(found: Dictionary) -> Dictionary:
	var read: Dictionary = {}
	for key: String in ["landed", "reads_as", "generic", "change"]:
		read[key] = str(found.get(key, "")).strip_edges()
	read["done"] = bool(found.get("done", false))
	if read["done"]:
		read["change"] = ""
	if str(read["landed"]).is_empty() or str(read["reads_as"]).is_empty() \
			or str(read["generic"]).is_empty() or (not read["done"] and str(read["change"]).is_empty()):
		return {"error": "not answered in full"}
	return read


static func _final_json(answer: Dictionary) -> String:
	return JSON.stringify({"landed": answer["landed"], "reads_as": answer["reads_as"],
		"generic": answer["generic"], "done": answer["done"], "change": answer["change"]})


const FINAL_THEN := ("edit_model, then view_model to see that it reads, then save_model, "
	+ "keeping what the creative pass added. If you are sure it is wrong for this subject, "
	+ "say why in a line.")

const FINAL_OPENING := ("Not finished yet: one last look with the fresh pair of eyes, now "
	+ "the creative pass is in. The judge is shown only the subject, the changes the first "
	+ "look asked for and the three pictures below, never what you meant it to be or how it "
	+ "was made, and asked what follows. Answer as that judge: from the pictures alone, "
	+ "saying what they show, not what you meant each part to be.")

const FINAL_ASK := ("Answer before any other call: %s, with landed (whether each change the "
	+ "first look asked for shows and worked), reads_as, generic, and done: true, with no "
	+ "change, only when nothing in it reads as generic; else change, the one change that "
	+ "would now most make it read as the subject. Then make it: " + FINAL_THEN)


## Whether the final look waits for its answer.
func final_waiting() -> bool:
	return final.has("refused") and not final.has("done") and not final.has("unanswered")


## What a call is told while the session's own final look waits, as
## not_yet is for the first: "" when it goes ahead. The answer and a save
## go ahead, and so do a call that only says (SAYS_ONLY) and another
## session's calls; [param by]'s every other call is refused until it answers
## or the look is let go of (_holds).
func final_not_yet(tool: String, by: String = "") -> String:
	if not final_waiting() or tool in [FINAL_TOOL, "save_model"] or tool in SAYS_ONLY \
			or not _holds(final, by, "fresh eyes: the final look"):
		return ""
	final["refused"] = int(final["refused"]) + 1
	print("fresh eyes: %s refused, the session's own final look unanswered" % tool)
	return ("Not yet: first answer the final fresh look the save asked for. Call %s with "
		% FINAL_TOOL + "landed, reads_as, generic, done and change, from the save's three "
		+ "pictures alone, as the judge would; then make the change.")


## The session's own final look, answered with FINAL_TOOL: kept ([member
## final]); done ends it, and the one change is to be made now.
func final_answered(input: Dictionary) -> String:
	if not final_waiting() and not late(final, "done"):
		return "Nothing to answer: the first save after the creative pass asks for this, once."
	var read: Dictionary = _final_read(input)
	if read.has("error"):
		return ("Answer in full: landed, reads_as, generic, and done with change: done true "
			+ "and no change only when nothing reads as generic, else the one change.")
	read["refused"] = final["refused"]
	final = read
	print("fresh eyes: the session's own final look (%d refused): %s" % [final["refused"],
		_final_json(final)])
	if final["done"]:
		return "Then it is finished as it stands: nothing in it reads as generic."
	return "Now make it: %s" % FINAL_THEN


## FINAL_TOOL, as a session is served it; its annotations are
## CommandSocket.HINTS'.
static func final_definition() -> Dictionary:
	return {"name": FINAL_TOOL, "description": ("Answer the final fresh look the first "
		+ "save after the creative pass asks for, from the three pictures it handed you "
		+ "alone: what landed of the changes the first look asked for, what the model reads "
		+ "as, what still reads as a generic box, and done, or the one change that would now "
		+ "most make it read as the subject. Only when a save asks."), "input_schema": FINAL}
