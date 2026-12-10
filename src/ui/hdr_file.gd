## A person's own light for Render (heroshot): a Radiance .hdr panorama,
## chosen from Render's Lighting (Your own .hdr…) or dropped on Render,
## checked at the edge and read on this device (StudioPanorama.own). It never
## leaves the device: no part of it is sent, saved with the model or kept
## after the app closes.
##
## On the desktop a file dialog; in a browser the page's own file picker,
## opened while the click that asked for it is still being handled, which
## refuses a file over StudioPanorama.OWN_MOST by its size before a byte of
## it is read. A dropped file is weighed by its length the same way first.
class_name HdrFile
extends Node

signal picked(place: StudioPanorama, name: String)
signal failed(why: String)

var _dialog: FileDialog
var _on_bytes: JavaScriptObject


## Open the picker: the desktop's dialog or the browser's.
func ask() -> void:
	if OS.has_feature("web"):
		_ask_browser()
		return
	if _dialog == null:
		_dialog = FileDialog.new()
		_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_dialog.access = FileDialog.ACCESS_FILESYSTEM
		_dialog.add_filter("*.hdr", "Radiance HDR panoramas")
		_dialog.size = Vector2i(760, 520)
		_dialog.title = "Light the model with your own .hdr"
		_dialog.file_selected.connect(read)
		add_child(_dialog)
	OpenFrom.ask(_dialog, "hdr")


## Read the file at [param path] (chosen, or dropped on Render), weighed
## before it is read.
func read(path: String) -> void:
	var called: String = path.get_file()
	if path.get_extension().to_lower() != "hdr":
		failed.emit("%s is not an .hdr file" % called)
		return
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		failed.emit("Could not read %s" % called)
		return
	if file.get_length() > StudioPanorama.OWN_MOST:
		failed.emit(_too_big(called))
		return
	take(file.get_buffer(file.get_length()), called)


## Said of a file over the cap, its name first as it is written.
static func _too_big(called: String) -> String:
	return "%s is over %d MB, the most your own light may be" % [called,
		StudioPanorama.OWN_MOST / (1024 * 1024)]


## [param bytes] of a file called [param called], as the light: picked, or
## failed with why in words.
func take(bytes: PackedByteArray, called: String) -> void:
	var made: Variant = StudioPanorama.own(bytes)
	if made is String:
		failed.emit("%s cannot light the model: %s" % [called, str(made)])
		return
	picked.emit(made as StudioPanorama, called)


func _ask_browser() -> void:
	_on_bytes = JavaScriptBridge.create_callback(_from_browser)
	var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if window == null:
		failed.emit("This build cannot open files")
		return
	window.brickworksPickHdr = _on_bytes
	JavaScriptBridge.eval("""
		(function () {
			var most = %d;
			var input = document.createElement('input');
			input.type = 'file';
			input.accept = '.hdr';
			input.style.display = 'none';
			document.body.appendChild(input);
			input.addEventListener('change', function () {
				var file = input.files && input.files[0];
				document.body.removeChild(input);
				if (!file) { window.brickworksPickHdr('', '', 0); return; }
				if (file.size > most) { window.brickworksPickHdr('', file.name, file.size); return; }
				var reader = new FileReader();
				reader.onload = function () {
					var parts = String(reader.result).split(',');
					window.brickworksPickHdr(parts[1] || '', file.name, file.size);
				};
				reader.onerror = function () { window.brickworksPickHdr('', file.name, 0); };
				reader.readAsDataURL(file);
			});
			input.click();
		})();
	""" % StudioPanorama.OWN_MOST, true)


func _from_browser(arguments: Array) -> void:
	if arguments.size() < 3:
		return
	var called: String = str(arguments[1])
	if called.is_empty():
		return
	if float(arguments[2]) > float(StudioPanorama.OWN_MOST):
		failed.emit(_too_big(called))
		return
	if str(arguments[0]).is_empty():
		failed.emit("Could not read %s" % called)
		return
	take(Marshalls.base64_to_raw(str(arguments[0])), called)
