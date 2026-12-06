## The moments of building a hand would feel, said once each, for whatever
## answers them: a sound and a buzz (FeelAudio), a part settling onto its
## studs (BuildFeel). The owner, 12-06: "magnetic snap, a settle click, live
## weak joints... and possibly an appealing audio tactile addition".
##
## Each is said where it happens, by the code that does it, and only for the
## person's own hand: a session's edit ([member Builder.acting] not "") and a
## check's Builder off the scene tree say nothing. Saying one changes nothing
## the act does.
##
## - [constant SEAT]: a part put down, seated on its studs or its joint
##   ({"brick": id, "part": its LDraw number}).
## - [constant LIFT]: a part, a figure or a selection taken off the model
##   into hand ({"brick": the first, "part"}).
## - [constant REFUSE]: a place refused: no room, or nowhere to go
##   ({"why": Builder.refusal's why}).
## - [constant STEP]: one step of a turn: the part in hand turned or tipped,
##   a selection turned or swung on its hinge, a ring's drag past a stop.
## - [constant UNDO], [constant REDO]: the person's own undo or redo, done.
## - [constant SAVE]: the model saved by the person (File, Save; not the
##   autosave).
## - [constant DONE]: a build step ended (Build, Next step).
##
## Answer by connecting a method to [signal fired] on [method hub], never a
## lambda: the hub is a static's, and a lambda kept in a static corrupted the
## heap at exit (static-callable-lambda-crash). A method's connection goes
## when its object does.
class_name FeelEvents
extends RefCounted

const SEAT := &"seat"
const LIFT := &"lift"
const REFUSE := &"refuse"
const STEP := &"step"
const UNDO := &"undo"
const REDO := &"redo"
const SAVE := &"save"
const DONE := &"done"

## Every event, in the order Settings, Sound and touch names them.
const ALL: Array[StringName] = [SEAT, LIFT, REFUSE, STEP, UNDO, REDO, SAVE, DONE]

## [param event] happened, [param detail] what it happened to.
signal fired(event: StringName, detail: Dictionary)
## Settings, Sound and touch changed, from anywhere: the status line's mute,
## the command, the page.
signal changed()

static var _hub: FeelEvents = null


## The one hub the app's events are said on.
static func hub() -> FeelEvents:
	if _hub == null:
		_hub = FeelEvents.new()
	return _hub


## Say [param event]: on the main thread alone (a worker's Builder, a
## check's, is no hand), and never for a session's edit.
static func fire(event: StringName, detail: Dictionary = {}) -> void:
	if OS.get_thread_caller_id() != OS.get_main_thread_id() or not Builder.acting.is_empty():
		return
	hub().fired.emit(event, detail)
