## Build it reads each step aloud (APP_UX12 unit 7, buildalong), as Tumbly
## does for its own models: the step's own words and no more. Its number,
## then what to find, by count, name and colour, the first three of them and
## how many more ("Step 3 of 24. 7 parts. 2 Brick 2 by 4, Red. And 4
## more."), never a page of text. In the app's language (Language), by the
## browser's own speech on the web (speechSynthesis, through the bridge
## below) and by the desktop's (DisplayServer.tts_*) where a voice for the
## language is installed; where none is, nothing is said, and the sound
## toggle is not offered.
##
## One quiet toggle in Build it's bar turns it off (BuildMode), kept on this
## device as One part is: off, nothing is spoken, and what was being said
## stops. On until a person turns it off: Build it is opened by a tap, for
## building at a table.
##
## Under a probe (--script) nothing is said out loud: the box that runs them
## is a person's desktop, with a voice. What would have been said is kept in
## [member heard], with when, for the probe to read; in a browser every
## utterance is told to the page too (window.brickworksSpoken: its words,
## language, when it was asked for and when the voice began), for a check to
## time from the tap.
class_name BuildVoice
extends RefCounted

## Where this device keeps the toggle, in the browser.
const KEPT := "brickworks.build.voice"
## The most lots named aloud; the rest are counted.
const NAMED := 3
## A voice's language, by the app's.
const LOCALES := {"en": "en-US", "de": "de-DE", "fr": "fr-FR", "es": "es-ES"}
## How a size is said ("Brick 2 x 4": two by four), by the app's language.
const BY := {"en": "by", "de": "mal", "fr": "par", "es": "por"}
## What the browser's speech is asked through. iOS Safari speaks only once
## a gesture has spoken first, and the app's own calls come in a frame, not
## in the gesture: the first finger lifted on the page says nothing, and
## from then on the app's words are said.
const BRIDGE := """(function(){
if (window.brickworksVoice) return true;
var spoken = window.brickworksSpoken = window.brickworksSpoken || [];
var can = typeof speechSynthesis !== 'undefined' && typeof SpeechSynthesisUtterance !== 'undefined';
var unlocked = false;
function unlock(){
	if (unlocked || !can) return;
	unlocked = true;
	try { speechSynthesis.speak(new SpeechSynthesisUtterance('')); } catch (e) {}
	document.removeEventListener('pointerup', unlock, true);
	document.removeEventListener('touchend', unlock, true);
}
if (can) {
	document.addEventListener('pointerup', unlock, true);
	document.addEventListener('touchend', unlock, true);
}
function voiceFor(lang){
	try {
		var all = speechSynthesis.getVoices() || [], base = lang.split('-')[0], near = null;
		for (var i = 0; i < all.length; i++) {
			var own = String(all[i].lang || '').replace('_', '-');
			if (own === lang) return all[i];
			if (!near && own.split('-')[0] === base) near = all[i];
		}
		return near;
	} catch (e) { return null; }
}
window.brickworksVoice = {
	can: function(){ return can; },
	say: function(text, lang, step){
		var said = {text: text, lang: lang, step: step, asked: performance.now(), started: -1, voice: ''};
		spoken.push(said);
		if (spoken.length > 60) spoken.shift();
		if (!can) return;
		try {
			speechSynthesis.cancel();
			var line = new SpeechSynthesisUtterance(text);
			line.lang = lang;
			var voice = voiceFor(lang);
			if (voice) { line.voice = voice; said.voice = voice.name; }
			line.onstart = function(){ said.started = performance.now(); };
			speechSynthesis.speak(line);
		} catch (e) { said.error = String(e); }
	},
	hush: function(){ try { if (can) speechSynthesis.cancel(); } catch (e) {} }
};
return true;
})()"""

## What would have been said under a probe: {"text", "lang", "step", "at"
## (ms)}, the newest last.
static var heard: Array[Dictionary] = []
## The toggle off the web: for this run, as the viewer writes nothing to disk.
static var _on_here: bool = true
static var _bridged: bool = false


## Whether a check runs the app: nothing is said out loud then.
static func _probing() -> bool:
	return OS.get_cmdline_args().has("--script")


## Whether this device can say a step: a browser with speech, a desktop with
## a voice for the app's language, or a probe's stand-in ear.
static func can_speak() -> bool:
	if _probing():
		return true
	if OS.has_feature("web"):
		_bridge()
		return bool(JavaScriptBridge.eval("!!(window.brickworksVoice && window.brickworksVoice.can())", true))
	return not _voice().is_empty()


## The desktop's voice for the app's language, or "" where it has none (or
## no speech at all: the project's text_to_speech setting, and a system
## voice service).
static func _voice() -> String:
	if not bool(ProjectSettings.get_setting("audio/general/text_to_speech", false)) \
			or not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var voices: PackedStringArray = DisplayServer.tts_get_voices_for_language(Language.current())
	return voices[0] if not voices.is_empty() else ""


static func _bridge() -> void:
	if _bridged or not OS.has_feature("web"):
		return
	_bridged = true
	JavaScriptBridge.eval(BRIDGE, true)


## Whether steps are read aloud on this device: on unless turned off.
static func recall() -> bool:
	if OS.has_feature("web"):
		var kept: Variant = JavaScriptBridge.eval(
			"(function(){try{return localStorage.getItem(%s)||''}catch(e){return ''}})()"
			% JSON.stringify(KEPT), true)
		return not (kept is String and kept == "0")
	return _on_here


static func keep(on: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){try{localStorage.setItem(%s,%s)}catch(e){}})()"
			% [JSON.stringify(KEPT), JSON.stringify("1" if on else "0")], true)
	else:
		_on_here = on


## [param words] said now, in the app's language, over whatever was being
## said; [param step] is the page they are for, for a check.
static func say(words: String, step: int) -> void:
	if words.is_empty():
		return
	var lang: String = str(LOCALES.get(Language.current(), "en-US"))
	if _probing():
		heard.append({"text": words, "lang": lang, "step": step, "at": Time.get_ticks_msec()})
		if heard.size() > 200:
			heard.pop_front()
		return
	if OS.has_feature("web"):
		_bridge()
		JavaScriptBridge.eval("window.brickworksVoice.say(%s,%s,%d)" % [JSON.stringify(words),
			JSON.stringify(lang), step], true)
		return
	var voice: String = _voice()
	if not voice.is_empty():
		DisplayServer.tts_speak(words, voice, 60, 1.0, 1.0, step, true)


## Whatever is being said, stopped.
static func hush() -> void:
	if _probing():
		return
	if OS.has_feature("web"):
		if _bridged:
			JavaScriptBridge.eval("window.brickworksVoice && window.brickworksVoice.hush()", true)
		return
	if bool(ProjectSettings.get_setting("audio/general/text_to_speech", false)) \
			and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()


## What a page says aloud, in the app's language: [param caption] its
## number ("Step 3 of 24"), [param note] what else it tells ("Put it on"),
## [param lots] its parts, and a part at a time [param part] of [param
## parts] (0 for the step whole). Nothing on the cover. The step's number is
## said with its whole, or with its first part; each later part alone.
static func words_for(page: int, caption: String, note: String, lots: Array[Dictionary],
		part: int = 0) -> String:
	if page <= 0:
		return ""
	var said := PackedStringArray()
	if part <= 1:
		said.append(_tr(caption.get_slice("\n", 0)))
	for piece: String in note.split(" · ", false):
		said.append(_tr(piece))
	if part > 0:
		if not lots.is_empty():
			said.append(_tr("%s, %s" % [lots[0]["name"], lots[0]["colour_name"]]))
		return _spoken(said)
	if lots.is_empty():
		said.append(_tr("No new parts"))
		return _spoken(said)
	var pieces: int = 0
	for lot: Dictionary in lots:
		pieces += int(lot["count"])
	if lots.size() > 1:
		said.append(_tr("%d parts" % pieces))
	var named: int = mini(lots.size(), NAMED)
	var rest: int = pieces
	for n: int in named:
		var lot: Dictionary = lots[n]
		said.append(_tr("%d × %s, %s" % [int(lot["count"]), lot["name"], lot["colour_name"]]))
		rest -= int(lot["count"])
	if rest > 0:
		said.append(_tr("And %d more." % rest).trim_suffix("."))
	return _spoken(said)


static func _tr(english: String) -> String:
	return String(TranslationServer.translate(english))


## The pieces as one short thing to say: a sentence each, a count's "×" said
## as nothing ("2 Brick"), and a size's "x" as the language says it ("2 by 4").
static func _spoken(said: PackedStringArray) -> String:
	var by: String = str(BY.get(Language.current(), "by"))
	var out := PackedStringArray()
	for piece: String in said:
		var line: String = piece.strip_edges().replace(" × ", " ")
		if line.is_empty():
			continue
		out.append(line.trim_suffix("."))
	var text: String = ". ".join(out) + "."
	# Each "x" before the next number, so "1 x 2 x 5" is said whole.
	var size := RegEx.create_from_string("(\\d) ?[x×] ?(?=\\d)")
	return size.sub(text, "$1 %s " % by, true)
