## The frame's one way to the app's commands (studioshell, 12-06): their
## words, keys, whether they can be used now, whether they are on, and
## running them. Today Shell holds them (Shell._define); the command registry
## (cmdregistry, src/core/commands.gd) replaces it, and only this file then
## changes: the rail, the selection's bar, the view tools and the status
## line ask here and nowhere else.
extends RefCounted

var shell: Shell


## Its words on the bar in English, for a control that says them in the
## language as it draws them (BwToolButton): said here as well, the bar held
## the language it was made in after another was chosen (langsweep).
func bar_english(name: String) -> String:
	var command: Variant = shell.command(name) if shell != null else null
	if command == null:
		return name
	return str(command.bar_label()).trim_suffix(" tool")


## Its words on a button with a fingertip's room: the registry's short words
## where it has them (Commands.SHORT), else its words without " tool".
func label(name: String) -> String:
	var command: Variant = shell.command(name) if shell != null else null
	if command == null:
		return name
	return TranslationServer.translate(str(command.bar_label())).trim_suffix(" tool")


## Its key in words ("Ctrl+S"), or "".
func key(name: String) -> String:
	return shell.key_words(name) if shell != null else ""


## Whether it can be used as things stand.
func can(name: String) -> bool:
	return shell != null and shell.can(name)


## 1 on, 0 off, -1 for a command that is neither.
func ticked(name: String) -> int:
	return shell.ticked(name) if shell != null else -1


func run(name: String) -> void:
	if shell != null:
		shell.run(name)


## The words and key together, for a tooltip: "Turn   R". In English, as a
## control holds its words and says them in the language as it draws them
## (Language): said here, the bar's tooltips held German, and a check reading
## them found no English (studio_words, trainfix2).
func tip(name: String, words_said: String = "") -> String:
	var command: Variant = shell.command(name) if shell != null else null
	var said: String = words_said if not words_said.is_empty() \
		else (str(command.words).trim_suffix("…") if command != null else name)
	var keys: String = key(name)
	return said if keys.is_empty() else "%s   %s" % [said, keys]
