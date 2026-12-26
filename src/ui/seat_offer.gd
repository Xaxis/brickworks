## The offer to seat an old model's parts on their studs, made once, when
## a model that needs it is opened.
##
## Models saved before 2026-10-10 can carry parts a tenth of a stud off
## their studs (see Seating). They open looking very slightly wrong — a
## wing tip, a flag, a plant not quite on the plate — with nothing to say
## why or what to do. A command-line tool fixed the files; nobody opening
## a model in the app would know it existed.
##
## So the app says what it found and asks one thing about it, as the design
## system asks (BwDialog; a BwSheet on a phone), once no other question is
## up: seat them, or leave them. Seating is one step to undo, like any
## other edit. It was a strip over the model in a blue of its own.
##
## Asked as a model opens only of the app's own ([method check_opened]):
## every save before 10 October 2026 was headed "0 Author: Brickworks", and
## no line of the app's own ("0 !BRICKWORKS") existed yet. A file anyone
## else wrote opens with its parts where its author put them, and nothing is
## said: the official 10179-1.mpd was asked, its default moving the
## author's part (uxplan15 F2). Tools › Seat parts on their studs still
## asks of any model ([method check]).
class_name SeatOffer
extends Node

var builder: Builder
var world: BrickWorld
var scenery: Dictionary = {}
var say: Callable = func(_line: String) -> void: pass
var edited: Callable = func() -> void: pass
## Off where nothing may change the model (the shared model's viewer).
var asks: bool = true
## Whether the model on the baseplate is a file someone else wrote
## (ModelStore.someone_elses).
var someone_elses: Callable = func() -> bool: return false

var _moves: Dictionary = {}
var _words: String = ""
var _dialog: BwDialog


## Look at the model on the baseplate: how many parts sit off their studs,
## asked about at once if any do (0 if none).
func check() -> int:
	_moves = Seating.misplaced(world, builder, scenery) if asks else {}
	if _moves.is_empty():
		_close()
		return 0
	var count: int = _moves.size()
	_words = ("%s in this model %s a fraction of a stud off %s studs, "
		+ "as models saved before 10 October 2026 can.") % [
		"One part" if count == 1 else "%d parts" % count,
		"sits" if count == 1 else "sit", "its" if count == 1 else "their"]
	if _dialog == null:
		_ask()
	return count


## [method check] as a model opens or comes back: of the app's own models
## alone, the only ones the old corner rule saved. Someone else's is asked
## nothing, and a question about the model before it goes.
func check_opened() -> int:
	if someone_elses.call():
		dismiss()
		return 0
	return check()


## The question, once no other is up (one surface at a time).
func _ask() -> void:
	while is_inside_tree() and not _moves.is_empty() and BwDialog.newest() != null:
		await get_tree().process_frame
	if not is_inside_tree() or _moves.is_empty():
		return
	_dialog = BwDialog.create(self, tr("Loose parts"), _words, tr("Seat them on their studs"), tr("Leave them"))
	# Up once the model has opened, seconds after any press: a press aimed at
	# the model or a panel as it comes goes on to them (BwDialog.unasked).
	_dialog.unasked = true
	Keymap.tell(_dialog.primary_button(), "Move each of them the fraction of a stud back onto its studs.\n"
		+ "One step: {undo|puts them back}.")
	_dialog.secondary_button().tooltip_text = tr("Keep the model exactly as it was saved")
	var answer: BwDialog.Result = await _dialog.ask()
	_dialog = null
	if _moves.is_empty():
		return
	if answer == BwDialog.Result.PRIMARY:
		seat()
	else:
		dismiss()


func seat() -> int:
	var moved: int = builder.move_bricks(_moves)
	_moves = {}
	_close()
	if moved > 0:
		edited.call()
		say.call(Keymap.filled("Seated %d %s on %s studs — {undo|takes it back}") % [moved,
			"part" if moved == 1 else "parts", "its" if moved == 1 else "their"])
	return moved


func dismiss() -> void:
	_moves = {}
	_close()


## Whether it is asking (its question up or about to be).
func showing() -> bool:
	return not _moves.is_empty()


func _close() -> void:
	if _dialog != null:
		var up: BwDialog = _dialog
		_dialog = null
		up.close(BwDialog.Result.DISMISSED)


func controls_by_name() -> Dictionary:
	if _dialog == null:
		return {}
	return {"seat_parts": _dialog.primary_button(), "leave_parts": _dialog.secondary_button()}
