extends RefCounted
## NameKey (ModelStore's constant). What two names share when they are one file's name on some disk the app
## runs on ([method of]): one Unicode form and one letter case. macOS (APFS)
## opens a file named "Café" with "e" + U+0301 for one named with "é", and
## Windows and macOS open "café" for "Café"; Linux and a browser's storage
## keep both. So a name typed in another form or case than a saved model's
## counted as free, and two models read the same in File › Open, or on macOS
## the write went over the other (renamerev2 F2).
##
## The form is Unicode's canonical one, as NFC compares: each character's
## canonical decomposition (data/name_canonical.txt, written from Unicode by
## tools/name_canonical.py, Godot having no normalisation of its own; Hangul
## by Unicode's arithmetic), its marks in canonical order. Then the case
## folded both ways, as the disks that keep one name fold it.

const TABLE := "res://data/name_canonical.txt"

## Read once, at the first name that needs it, by whichever thread asks
## first: a Save's checks run on a worker too.
static var _lock := Mutex.new()
static var _read: bool = false
## Code point: its whole canonical decomposition.
static var _parts: Dictionary = {}
## Code point: its combining class, for those not 0.
static var _classes: Dictionary = {}


## The key of [param text]: two texts with one key are one file's name on
## Windows or macOS. A text of only the first 192 code points (no letter
## there decomposes) is only folded.
static func of(text: String) -> String:
	var plain: bool = true
	for character: String in text:
		if character.unicode_at(0) >= 0xC0:
			plain = false
			break
	if plain:
		return text.to_upper().to_lower()
	return canonical(canonical(text).to_upper().to_lower())


## [param text] in Unicode's canonical decomposed form (NFD): two texts NFC
## calls one are one here too.
static func canonical(text: String) -> String:
	_need()
	var codes := PackedInt32Array()
	for character: String in text:
		_decompose(character.unicode_at(0), codes)
	# Each run of marks in canonical order, a stable sort by class.
	var at: int = 0
	while at < codes.size():
		if not _classes.has(codes[at]):
			at += 1
			continue
		var end: int = at
		while end < codes.size() and _classes.has(codes[end]):
			end += 1
		for n: int in range(at + 1, end):
			var code: int = codes[n]
			var kind: int = _classes[code]
			var back: int = n - 1
			while back >= at and int(_classes[codes[back]]) > kind:
				codes[back + 1] = codes[back]
				back -= 1
			codes[back + 1] = code
		at = end
	var out := PackedStringArray()
	for code: int in codes:
		out.append(char(code))
	return "".join(out)


static func _decompose(code: int, into: PackedInt32Array) -> void:
	# Hangul syllables, by Unicode's arithmetic (its chapter 3.12).
	if code >= 0xAC00 and code <= 0xD7A3:
		var index: int = code - 0xAC00
		into.append(0x1100 + index / 588)
		into.append(0x1161 + (index % 588) / 28)
		if index % 28 != 0:
			into.append(0x11A7 + index % 28)
		return
	var parts: Variant = _parts.get(code)
	if parts == null:
		into.append(code)
	else:
		into.append_array(parts)


static func _need() -> void:
	_lock.lock()
	if not _read:
		_read = true
		var file: FileAccess = FileAccess.open(TABLE, FileAccess.READ)
		if file == null:
			push_error("NameKey: %s could not be read: names compare by case alone" % TABLE)
		else:
			for line: String in file.get_as_text().split("\n", false):
				var words: PackedStringArray = line.split(" ", false)
				if words.size() >= 3 and words[0] == "d":
					var parts := PackedInt32Array()
					for n: int in range(2, words.size()):
						parts.append(words[n].hex_to_int())
					_parts[words[1].hex_to_int()] = parts
				elif words.size() == 4 and words[0] == "c":
					for code: int in range(words[1].hex_to_int(), words[2].hex_to_int() + 1):
						_classes[code] = words[3].to_int()
			file.close()
	_lock.unlock()
