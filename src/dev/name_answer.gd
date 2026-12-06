## The app's name question (NameQuestion) answered for a probe, as a person
## answers it: the name typed into its field and its primary pressed.
##
##   const NameAnswer := preload("res://src/dev/name_answer.gd")
##   await _key(KEY_G, true)
##   var said: String = await NameAnswer.answer(_verbs, "Wing")
##   _check("Ctrl-G asks the name and takes Wing (%s)" % said, said.is_empty())
##
## Make a sub-assembly asked by an AcceptDialog until questions (12-06), and
## seven probes answered it by its `confirmed` signal: on the BwDialog it is
## now that is no member, and each stopped at its setup (wide150 at 390,
## phonebar). This is the one place a probe answers it.
##
## No class_name: preloaded where it is used, so the class list a checkout
## was imported with stays its own (as AppHeader).
extends RefCounted

## Frames the question has to come up in: a command said first comes up
## frames after its key (keep_text_probe._name_it, rel-m372).
const FRAMES := 240


## [param name] typed into [param asker]'s name question (EditVerbs: its
## _naming and _name_field) and its primary pressed, once the question is
## up; back once the answer has been taken. "" when it was, or what went
## wrong.
static func answer(asker: Object, name: String) -> String:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var dialog: BwDialog = null
	for _n: int in FRAMES:
		dialog = asker.get("_naming") as BwDialog
		if dialog != null and dialog.visible:
			break
		await tree.process_frame
	var field: LineEdit = asker.get("_name_field") as LineEdit
	if dialog == null or not dialog.visible or field == null:
		return "no name question came up in %d frames" % FRAMES
	field.text = name
	# As typing tells it: the question says whether the name will do, and
	# its primary is live only while it will.
	field.text_changed.emit(name)
	var primary: Button = dialog.primary_button()
	if primary.disabled:
		return "the question would not take %s" % name
	primary.pressed.emit()
	for _n: int in FRAMES:
		if asker.get("_naming") == null:
			return ""
		await tree.process_frame
	return "the question stayed up after %s was given" % name
