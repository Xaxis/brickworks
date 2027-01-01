## A language's words cost a start no more than the lines it draws (phonestart, 2027-01-01). Language.Words
## made every pattern of its 2,596 (Spanish) and learned every word of its 8,000 entries as the file was read,
## and a line with no entry was tried against every pattern that begins with a place, again at every way its
## places split: 0.4 s of a Spanish phone start's on this box before its first screen, several times that on
## a phone (the studio's start in the field: phone Chrome 12.7 s, two in three of those starts in Spanish).
## Now a first word's patterns are made when a line first asks for them, each pattern whole only when a line
## begins and ends with its own words, the interface's words learned when a line first needs them, and each
## line asked again inside one find answered from that find's own memory.
##
##   godot --headless --path . --script src/dev/lang_lazy_probe.gd
##
## Checks: (1) a Words just made holds its entries unmade (_raw), no pattern made (_patterns) and no word
## learned; a line found makes only the first words it asked for. (2) The dearest line of a Spanish start
## ("Studs across, in eights: …", 316 asks of _find before) is worked out in at most 100. (3) Every line in
## SAID is found as the base's Words found it (c712fe772, before this change), in de, fr and es: lines of the
## start, the entries with their places filled, translations fed back, lines joined. (4) Four threads finding
## them at once on one Words find the same. (5) The interface's words learned once each are the words learned
## entry by entry. Exits non-zero when a check fails.
extends SceneTree

const WATCHDOG := 300.0
const DEAR := "Studs across, in eights: baseplates are cut in eights"

var _failures: int = 0


class Counting extends Language.Words:
	var worked: int = 0

	func _find_once(text: String, depth: int, kept: Array) -> String:
		worked += 1
		return super(text, depth, kept)


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, ok: bool) -> bool:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1
	return ok


static func _words(code: String) -> Language.Words:
	var words := Language.Words.new(load("res://locale/%s.po" % code) as Translation)
	words.locale = code
	words.capitals = code in Language.CAPITALISED
	words.thousands = str(Language.THOUSANDS.get(code, ","))
	return words


func _run() -> void:
	create_timer(WATCHDOG).timeout.connect(func() -> void:
		print("lang_lazy_probe: FAILED, not finished in %d s" % int(WATCHDOG))
		quit(1))
	# (1) Nothing made before a line asks.
	var words: Language.Words = _words("es")
	var raw: Variant = words.get("_raw")
	var entries: int = 0
	if raw is Dictionary:
		for first: Variant in raw:
			entries += (raw[first] as Array).size()
	_check("a Words just made keeps its %d patterns unmade (_raw)" % entries, entries > 1000)
	_check("and has made none (%d first words made)" % words._patterns.size(), words._patterns.is_empty())
	_check("nor learned the interface's words (%d)" % words._interface.size(), words._interface.is_empty()
		and not bool(words.get("_interface_learned")))
	var said: String = words.find("Opened Car · 61 parts")
	_check("a line found (%s) makes only the first words it asks for: %d of %d" % [said, words._patterns.size(),
		raw.size() if raw is Dictionary else 0], not said.is_empty() and words._patterns.size() > 0
		and words._patterns.size() < 20)
	# (2) The dearest line worked out once per (depth, line).
	var counting := Counting.new(load("res://locale/es.po") as Translation)
	counting.locale = "es"
	var began: int = Time.get_ticks_usec()
	counting.find(DEAR)
	var ms: float = (Time.get_ticks_usec() - began) / 1000.0
	_check("%s worked out in %d steps (316 before), %.0f ms" % [DEAR, counting.worked, ms],
		counting.worked > 0 and counting.worked <= 100)
	# (3) Every line as before.
	for code: String in SAID:
		var in_code: Language.Words = _words(code)
		var differ: int = 0
		for pair: Array in SAID[code]:
			var now: String = in_code.find(str(pair[0]))
			if now != str(pair[1]):
				differ += 1
				print("    %s: %s was %s, now %s" % [code, JSON.stringify(pair[0]), JSON.stringify(pair[1]),
					JSON.stringify(now)])
		_check("%s: %d lines found as before" % [code, (SAID[code] as Array).size() - differ], differ == 0)
	# (4) Four threads at once on one Words, each finding every line.
	var shared: Language.Words = _words("es")
	var threads: Array[Thread] = []
	var results: Array = [[], [], [], []]
	for n: int in 4:
		var thread := Thread.new()
		var into: Array = results[n]
		thread.start(func() -> void:
			for pair: Array in SAID["es"]:
				into.append(shared.find(str(pair[0]))))
		threads.append(thread)
	for thread: Thread in threads:
		thread.wait_to_finish()
	var agree: bool = true
	for n: int in 4:
		for i: int in (SAID["es"] as Array).size():
			if i >= (results[n] as Array).size() or str(results[n][i]) != str(SAID["es"][i][1]):
				agree = false
	_check("four threads at once on one Words find every line as before", agree)
	# (5) The interface's words, learned each once, are those learned entry by entry.
	var fresh: Language.Words = _words("es")
	var learned: Array = fresh._interface_words().keys()
	var by_entry: Dictionary = {}
	var places: Translation = load("res://locale/es.po") as Translation
	for english: String in places.get_message_list():
		var texts: Array[String] = [english]
		var plural: String = str(fresh._plural_of.get(english, ""))
		if not plural.is_empty():
			texts.append(plural)
		for text: String in texts:
			for word: String in text.replace("\n", " ").split(" ", false):
				word = Language.Words._bare(word)
				var first: int = word.unicode_at(0) if word.length() > 1 else 0
				if first >= 97 and first <= 122 and not Language.NAME_JOINS.has(word) \
						and fresh._code.search(word) == null:
					by_entry[word] = true
	var entry_words: Array = by_entry.keys()
	learned.sort()
	entry_words.sort()
	_check("the interface's words learned once each: %d, entry by entry: %d, the same" % [learned.size(),
		entry_words.size()], learned == entry_words and learned.size() > 1000)
	print("lang_lazy_probe: %s" % ("FAILED" if _failures else "ok"))
	quit(1 if _failures else 0)


## What the base's Words said for each line (tools: bench/results/phonestart-2026-12-31/tools/gen_golden.gd): a
## line with no translation is "".
const SAID := {
	"de": [
		["Ver", ""],
		["Suelo", ""],
		["Crear un subconjunto…", ""],
		["Look at the model default view · Look at the model from the back", "Das Modell in der Standardansicht ansehen · Das Modell von hinten ansehen"],
		["Cualquier comando por su nombre o su menú: escribe unas letras y pulsa Enter", ""],
		["copiar una pieza; en el vacío, dibujar un recuadro alrededor de varias", ""],
		["The model's 1,575th colour: it has 1,575", ""],
		["Press brickmanbill, brickmanbill, brickmanbill or brickmanbill to move the selected part, or drag it.", "Drücke brickmanbill, brickmanbill, brickmanbill oder brickmanbill, um das ausgewählte Teil zu verschieben, oder ziehe es."],
		["Winch · Cockpit", "Seilwinde · Cockpit"],
		["glow in the dark", "nachleuchtend"],
		["Placing it is kept as it was on it is kept as it was: click puts it there", "it is kept as it was auf it is kept as it was absetzen: Ein Klick setzt es dort ab"],
		["Doble clic para editar dentro; arrastrar sobre otro para anidarlo", ""],
		["1 pieza quitada", ""],
		["it is kept as it was is a sub-assembly of its own now: editing it changes no other", "it is kept as it was ist jetzt eine eigene Baugruppe: Änderungen daran ändern keine andere"],
		["Turned 1 part Red Brick 2 x 4°", "1 Teil um Red Brick 2 x 4° gedreht"],
		["Red Brick 2 x 4 is levered off Red Brick 2 x 4 on 1 stud with Red Brick 2 x 4 g past it, Red Brick 2 x 4x its studs' working load", "Red Brick 2 x 4 wird von Red Brick 2 x 4 auf 1 Noppe abgehebelt, mit Red Brick 2 x 4 g darüber hinaus, das Red Brick 2 x 4-Fache der Arbeitslast ihrer Noppen"],
		["merged 1,575 parts into a Red Brick 2 x 4", ""],
		["Ruta:", ""],
		["The gallery answered 12.", "Die Galerie antwortete 12."],
		["again: %s…", "Noch einmal: %s…"],
		["up to %s triangles; this model is %s.", "Bis zu %s Dreiecke; dieses Modell hat %s."],
		["3 Dec 3 at Car", "3. Dez. 3 um Auto"],
		["Updated at this link, %d parts · Version %d is up at this link, and version %d is kept at its own", "Unter diesem Link aktualisiert, %d Teile · Version %d ist unter diesem Link online, und Version %d bleibt unter ihrem eigenen"],
		["el aspecto de las instrucciones", ""],
		["Enviar con ello", ""],
		["Catalog data: Rebrickable · Used with the acknowledgement Rebrickable's terms ask for.", "Katalogdaten: Rebrickable · Verwendet mit der Nennung, die die Bedingungen von Rebrickable verlangen."],
		["Studs across, in eights: baseplates are cut in eights", ""],
		["Show printed and stickered parts", "printed and stickered Teile zeigen"],
		["4.5 × 10.8 studs, 15 plates high · 3.60 × 8.64 × 4.96 cm", "4.5 × 10.8 Noppen, 15 Platten hoch · 3.60 × 8.64 × 4.96 cm"],
		["Back to one view, F8", "Zurück zu einer Ansicht, F8"],
		["Opened Car · 61 parts", "Auto geöffnet · 61 Teile"],
		["Car — Brickworks 0.20.7", "Auto — Brickworks 0.20.7"],
		["Opacity, percent", "Deckkraft, percent"],
		["Z: De delante hacia atrás, en espigas", "Z: De delante hacia atrás, en espigas"],
		["Placa 2×4, 3020", ""],
		["61 parts", "61 Teile"],
		["Glitter Trans Neon Green", ""],
		["Red, solid", "Rot, deckend"],
		["Car", "Auto"],
		["Copy", "Kopieren"],
		["Saved view 3", "Gespeicherte Ansicht 3"],
		["Parts browser", "Teilebrowser"],
		["Turn the view left", "Ansicht nach links drehen"],
		["Compare", "Vergleichen"],
		["Share", "Teilen"],
		["Search parts", "Teile suchen"],
		["Orange", "Orange"],
		["Titanium Metallic", ""],
		["Steps", "Schritte"],
		["3622", ""],
		["20 prints and versions inside", "20 Drucke und Versionen darin"],
		["Verde brillante", ""],
	],
	"fr": [
		["Ver", ""],
		["Suelo", ""],
		["Crear un subconjunto…", ""],
		["Look at the model default view · Look at the model from the back", "Regarder le modèle en vue par défaut · Regarder le modèle de dos"],
		["Cualquier comando por su nombre o su menú: escribe unas letras y pulsa Enter", ""],
		["copiar una pieza; en el vacío, dibujar un recuadro alrededor de varias", ""],
		["The model's 1,575th colour: it has 1,575", ""],
		["Press brickmanbill, brickmanbill, brickmanbill or brickmanbill to move the selected part, or drag it.", "Appuyez sur brickmanbill, brickmanbill, brickmanbill ou brickmanbill pour déplacer la pièce sélectionnée, ou faites-la glisser."],
		["Winch · Cockpit", "Treuil · Cockpit"],
		["glow in the dark", "phosphorescent"],
		["Placing it is kept as it was on it is kept as it was: click puts it there", "Pose de it is kept as it was sur it is kept as it was : un clic la pose là"],
		["Doble clic para editar dentro; arrastrar sobre otro para anidarlo", ""],
		["1 pieza quitada", ""],
		["it is kept as it was is a sub-assembly of its own now: editing it changes no other", "it is kept as it was est maintenant un sous-ensemble à part : le modifier n'en change aucun autre"],
		["Turned 1 part Red Brick 2 x 4°", "1 pièce tournée de Red Brick 2 x 4°"],
		["Red Brick 2 x 4 is levered off Red Brick 2 x 4 on 1 stud with Red Brick 2 x 4 g past it, Red Brick 2 x 4x its studs' working load", "Red Brick 2 x 4 fait levier sur Red Brick 2 x 4 sur 1 tenon, avec Red Brick 2 x 4 g au-delà, Red Brick 2 x 4 fois la charge de travail de ses tenons"],
		["merged 1,575 parts into a Red Brick 2 x 4", ""],
		["Ruta:", ""],
		["The gallery answered 12.", "La galerie a répondu 12."],
		["again: %s…", "de nouveau : %s…"],
		["up to %s triangles; this model is %s.", "jusqu'à %s triangles ; ce modèle en a %s."],
		["3 Dec 3 at Car", "3 déc. 3 à Voiture"],
		["Updated at this link, %d parts · Version %d is up at this link, and version %d is kept at its own", "Mis à jour à ce lien, %d pièces · La version %d est en ligne à ce lien, et la version %d est gardée au sien"],
		["el aspecto de las instrucciones", ""],
		["Enviar con ello", ""],
		["Catalog data: Rebrickable · Used with the acknowledgement Rebrickable's terms ask for.", "Données du catalogue : Rebrickable · Utilisées avec la mention que demandent les conditions de Rebrickable."],
		["Studs across, in eights: baseplates are cut in eights", ""],
		["Show printed and stickered parts", "Afficher printed and stickered pièces"],
		["4.5 × 10.8 studs, 15 plates high · 3.60 × 8.64 × 4.96 cm", "4.5 × 10.8 tenons, 15 plaques de haut · 3.60 × 8.64 × 4.96 cm"],
		["Back to one view, F8", "Revenir à une seule vue, F8"],
		["Opened Car · 61 parts", "Voiture ouvert · 61 pièces"],
		["Car — Brickworks 0.20.7", "Voiture — Brickworks 0.20.7"],
		["Opacity, percent", "Opacité, percent"],
		["Z: De delante hacia atrás, en espigas", "Z : De delante hacia atrás, en espigas"],
		["Placa 2×4, 3020", ""],
		["61 parts", "61 pièces"],
		["Glitter Trans Neon Green", ""],
		["Red, solid", "Rouge, opaque"],
		["Car", "Voiture"],
		["Copy", "Copier"],
		["Saved view 3", "Vue enregistrée 3"],
		["Parts browser", "Explorateur de pièces"],
		["Turn the view left", "Tourner la vue vers la gauche"],
		["Compare", "Comparer"],
		["Share", "Partager"],
		["Search parts", "Rechercher des pièces"],
		["Orange", "Orange"],
		["Titanium Metallic", ""],
		["Steps", "Étapes"],
		["3622", ""],
		["20 prints and versions inside", "20 impressions et versions dedans"],
		["Verde brillante", ""],
	],
	"es": [
		["Ver", ""],
		["Suelo", ""],
		["Crear un subconjunto…", ""],
		["Look at the model default view · Look at the model from the back", "Mirar el modelo en la vista predeterminada · Mirar el modelo desde atrás"],
		["Cualquier comando por su nombre o su menú: escribe unas letras y pulsa Enter", ""],
		["copiar una pieza; en el vacío, dibujar un recuadro alrededor de varias", ""],
		["The model's 1,575th colour: it has 1,575", ""],
		["Press brickmanbill, brickmanbill, brickmanbill or brickmanbill to move the selected part, or drag it.", "Pulsa brickmanbill, brickmanbill, brickmanbill o brickmanbill para mover la pieza seleccionada, o arrástrala."],
		["Winch · Cockpit", "Cabrestante · Cabina"],
		["glow in the dark", "fosforescente"],
		["Placing it is kept as it was on it is kept as it was: click puts it there", "Colocando it is kept as it was sobre it is kept as it was: un clic la deja ahí"],
		["Doble clic para editar dentro; arrastrar sobre otro para anidarlo", ""],
		["1 pieza quitada", ""],
		["it is kept as it was is a sub-assembly of its own now: editing it changes no other", "it is kept as it was es ahora un subconjunto propio: editarlo no cambia ningún otro"],
		["Turned 1 part Red Brick 2 x 4°", "1 pieza girada Red Brick 2 x 4°"],
		["Red Brick 2 x 4 is levered off Red Brick 2 x 4 on 1 stud with Red Brick 2 x 4 g past it, Red Brick 2 x 4x its studs' working load", "Red Brick 2 x 4 hace palanca sobre Red Brick 2 x 4 en 1 espiga, con Red Brick 2 x 4 g más allá, Red Brick 2 x 4 veces la carga de trabajo de sus espigas"],
		["merged 1,575 parts into a Red Brick 2 x 4", ""],
		["Ruta:", ""],
		["The gallery answered 12.", "La galería respondió 12."],
		["again: %s…", "de nuevo: %s…"],
		["up to %s triangles; this model is %s.", "hasta %s triángulos; este modelo tiene %s."],
		["3 Dec 3 at Car", "3 dic. 3 a las Coche"],
		["Updated at this link, %d parts · Version %d is up at this link, and version %d is kept at its own", "Actualizado en este enlace, %d piezas · La versión %d está en este enlace, y la versión %d se conserva en el suyo"],
		["el aspecto de las instrucciones", ""],
		["Enviar con ello", ""],
		["Catalog data: Rebrickable · Used with the acknowledgement Rebrickable's terms ask for.", "Datos del catálogo: Rebrickable · Usados con el reconocimiento que piden las condiciones de Rebrickable."],
		["Studs across, in eights: baseplates are cut in eights", ""],
		["Show printed and stickered parts", "Mostrar printed and stickered piezas"],
		["4.5 × 10.8 studs, 15 plates high · 3.60 × 8.64 × 4.96 cm", "4.5 × 10.8 espigas, 15 placas de alto · 3.60 × 8.64 × 4.96 cm"],
		["Back to one view, F8", "Volver a una sola vista, F8"],
		["Opened Car · 61 parts", "Coche abierto · 61 piezas"],
		["Car — Brickworks 0.20.7", "Coche — Brickworks 0.20.7"],
		["Opacity, percent", "Opacidad, percent"],
		["Z: De delante hacia atrás, en espigas", "Z: De delante hacia atrás, en espigas"],
		["Placa 2×4, 3020", ""],
		["61 parts", "61 piezas"],
		["Glitter Trans Neon Green", ""],
		["Red, solid", "Rojo, opaco"],
		["Car", "Coche"],
		["Copy", "Copiar"],
		["Saved view 3", "Vista guardada 3"],
		["Parts browser", "Explorador de piezas"],
		["Turn the view left", "Girar la vista a la izquierda"],
		["Compare", "Comparar"],
		["Share", "Compartir"],
		["Search parts", "Buscar piezas"],
		["Orange", "Naranja"],
		["Titanium Metallic", ""],
		["Steps", "Pasos"],
		["3622", ""],
		["20 prints and versions inside", "20 impresiones y versiones dentro"],
		["Verde brillante", ""],
	],
}
