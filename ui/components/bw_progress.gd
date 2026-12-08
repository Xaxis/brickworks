## Work over a second that knows how far along it is (docs/APP_DESIGN_SYSTEM.md
## "Loading"): its words, then a thin bar that fills, where that work's
## surface is: a dialog's foot (a render, an export, an upload), never over
## the model. The studio's own long work (opening a big model) says the same
## in the status line (Working).
##
##   var progress := BwProgress.make("Rendering")
##   dialog_foot.add_child(progress)
##   progress.count(12, 40, "frames")     # "Rendering · 12 of 40 frames"
##   progress.share(0.3)                  # or a share, "Rendering · 30%"
##
## Its height is the same busy or idle (hidden, it keeps no room), so a foot
## that shows it does not move when it goes.
class_name BwProgress
extends VBoxContainer

## The bar's height, in units: a line, not a block.
const THICK := 4.0

var words: Label
var bar: ProgressBar
var _what: String = ""


## [param what] being done; [param said] the surface's own line of words to
## say it in, where it has one (a dialog's status line), else one of its own.
static func make(what: String = "", said: Label = null) -> BwProgress:
	var made := BwProgress.new()
	made.name = "BwProgress"
	made.theme_type_variation = &"FieldColumn"
	made.words = said
	if made.words == null:
		made.words = Label.new()
		made.words.name = "Words"
		made.words.theme_type_variation = &"StatusText"
		made.words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	made.add_child(made.words)
	made.bar = ProgressBar.new()
	made.bar.name = "Bar"
	made.bar.show_percentage = false
	made.bar.min_value = 0.0
	made.bar.max_value = 1.0
	made.bar.custom_minimum_size = Vector2(0, THICK)
	made.bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_child(made.bar)
	if not what.is_empty():
		made.say(what)
	return made


## What is being done, without a count yet.
func say(what: String) -> void:
	_what = what
	words.text = what
	bar.value = 0.0


## [param done] of [param total] [param noun]: "Opening Orthanc · 1,240 of 2,497 parts".
func count(done: int, total: int, noun: String = "") -> void:
	bar.value = clampf(float(done) / float(total), 0.0, 1.0) if total > 0 else 0.0
	var counted: String = "%s of %s" % [grouped(done), grouped(total)]
	words.text = "%s · %s%s" % [_what, counted, (" " + noun) if not noun.is_empty() else ""] \
		if not _what.is_empty() else counted


## [param of] of the way (0 to 1): "Rendering · 30%".
func share(of: float, said: String = "") -> void:
	if not said.is_empty():
		_what = said
	bar.value = clampf(of, 0.0, 1.0)
	words.text = "%s · %d%%" % [_what, roundi(bar.value * 100.0)] if not _what.is_empty() \
		else "%d%%" % roundi(bar.value * 100.0)


## 2497 as "2,497".
static func grouped(n: int) -> String:
	var digits: String = str(absi(n))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out
