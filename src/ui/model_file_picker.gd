## Choosing a model file to open: LDraw, BrickLink Studio's .io, or LEGO
## Digital Designer's .lxf.
##
## The file is read as bytes, not as text, because an .io is a zip: read as
## text in a browser it came back mangled, and a model made in Studio — the
## most used hand-building tool there is — could not be brought in at all.
## LDraw files are text and are read as such once their bytes are in.
## What comes out is always LDraw text, for ModelStore.open_text.
class_name ModelFilePicker
extends Node

const MAX_BYTES := 16 * 1024 * 1024

signal picked(text: String, name: String)
signal failed(why: String)

## What the last file picked left out, in a sentence (an LDD part with no
## LDraw match): "" when nothing was.
var notes: String = ""
## The last file's name, for the sentence saying why it did not open
## (ModelBar.not_opened_words): "" before one was chosen.
var last_name: String = ""
## The last file's path on the desktop, which the model is bound to
## (ModelBar.bind_file); "" on the web, where a file picked has none.
var last_path: String = ""
## The parts the model opens into: a Studio file's parts it has not got are
## taken from the file (StudioIo.read).
var library: PartLibrary

var _dialog: FileDialog
var _on_bytes: JavaScriptObject


## Ask for a file. Called straight from the click that wanted it: a browser
## opens its file chooser only while that click is still being handled.
func ask() -> void:
	if OS.has_feature("web"):
		_ask_browser()
		return
	if _dialog == null:
		_dialog = FileDialog.new()
		_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_dialog.add_filter("*.ldr, *.mpd, *.dat, *.io, *.lxf, *.lxfml", "Models (LDraw, Studio, LDD)")
		_dialog.title = "Open a model"
		_dialog.size = Vector2i(760, 520)
		_dialog.file_selected.connect(func(path: String) -> void:
			take(FileAccess.get_file_as_bytes(path), path.get_file(), path))
		add_child(_dialog)
	OpenFrom.ask(_dialog, "model")


## A file's bytes and name, made into LDraw text and handed on; [param path]
## its path on the desktop ([member last_path]).
func take(bytes: PackedByteArray, file_name: String, path: String = "") -> void:
	last_name = file_name
	last_path = path
	var made: Dictionary = read(bytes, file_name, library)
	notes = str(made["note"])
	if not str(made["error"]).is_empty():
		failed.emit(str(made["error"]))
		return
	picked.emit(str(made["text"]), file_name)


## A model file's bytes made into LDraw text: {text, note, error}, the note
## saying what it left out and the error why there is no text. Also how a
## file the system hands the app to open is read (Main._open_given).
static func read(bytes: PackedByteArray, file_name: String, parts: PartLibrary) -> Dictionary:
	if bytes.is_empty():
		return {"text": "", "note": "", "error": "could not read that file"}
	if bytes.size() > MAX_BYTES:
		return {"text": "", "note": "", "error": "that file is too large"}
	match file_name.get_extension().to_lower():
		"io":
			var studio: Dictionary = StudioIo.read(bytes, parts)
			# Studio's own prints and Part Designer parts, carried in.
			return {"text": str(studio.get("text", "")), "note": str(studio.get("note", "")),
				"error": str(studio["error"])}
		"lxf", "lxfml":
			var ldd: Dictionary = LddLxf.read(bytes, file_name.get_basename())
			return {"text": str(ldd.get("text", "")), "note": str(ldd.get("note", "")),
				"error": str(ldd["error"])}
	return {"text": LdrModel.text_of(bytes), "note": "", "error": ""}


func _ask_browser() -> void:
	_on_bytes = JavaScriptBridge.create_callback(_from_browser)
	var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if window == null:
		failed.emit("this build cannot open files")
		return
	window.brickworksPickModelFile = _on_bytes
	JavaScriptBridge.eval("""
		(function () {
			var input = document.createElement('input');
			input.type = 'file';
			input.accept = '.ldr,.mpd,.dat,.io,.lxf,.lxfml';
			input.style.display = 'none';
			document.body.appendChild(input);
			input.addEventListener('change', function () {
				var file = input.files && input.files[0];
				document.body.removeChild(input);
				if (!file) { window.brickworksPickModelFile('', ''); return; }
				var reader = new FileReader();
				reader.onload = function () {
					var url = String(reader.result);
					window.brickworksPickModelFile(url.substring(url.indexOf(',') + 1), file.name);
				};
				reader.onerror = function () { window.brickworksPickModelFile('', ''); };
				reader.readAsDataURL(file);
			});
			input.click();
		})();
	""", true)


func _from_browser(arguments: Array) -> void:
	if arguments.size() < 2 or str(arguments[0]).is_empty():
		failed.emit("no model chosen")
		return
	take(Marshalls.base64_to_raw(str(arguments[0])), str(arguments[1]))
