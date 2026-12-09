## Was that a trackpad or a mouse wheel, and how far did it go?
##
## On a Mac the window tells you: two-finger scrolling arrives as a pan
## gesture and pinching as a magnify gesture, each unmistakable. In a
## browser it does not. Both come through as wheel events, so a camera
## that treats every wheel as a mouse wheel gives a laptop the one
## gesture it did not want — and the web build is the one most people
## use.
##
## They are still distinguishable, just not by type:
## - A pinch arrives as a wheel event with ctrl held (Chrome, Edge and
##   Firefox; Safari's gesture events are made into such wheels by the
##   page, src/boot/shell.html), which nothing else does.
## - A mouse's notch is whole: lines in Firefox (deltaMode 1), 100 or 120
##   pixels in Chrome on Windows and Linux, and in Chrome and Safari on a
##   Mac a whole number of 4.000244140625 pixels, macOS's tenth of a line
##   (slow notches 4.0002, spun ones 8.0005, 40.002...). A wheel that
##   scrolls finely sends small whole numbers, straight up and down.
## - A trackpad's two fingers send fractions that are not a Mac's notch,
##   go a little sideways, and run down to ones and twos as they glide.
##
## The Mac's notch was read as a trackpad, fractional and under 50, from
## 2026-09-21 until zoomfix (12-09): with a mouse in Chrome on a Mac the
## wheel tipped the model until the tilt stopped, and then did nothing.
##
## The reading is sticky for a moment, because a fast swipe accelerates
## into deltas as large as a wheel click's and would otherwise change
## its mind halfway through.
##
## And how far: a pinch is one event a frame, each a few pixels, so a step
## of the wheel's for each zoomed a pinch to 1.4 times as far as five
## times (zoomfix); a fine wheel's eighth of a notch was a whole notch.
## [method size] says how far the last went, in notches for a wheel and in
## the pinch's own pixels for a pinch.
class_name WheelKind
extends RefCounted

const TRACKPAD := 1
const PINCH := 2

## How long a trackpad stays believed after the last small delta, in
## milliseconds — long enough to cover the accelerated middle of a
## swipe, short enough that picking up a mouse is noticed.
const STICKY_MS := 1500

static var _ready: bool = false


static func install() -> void:
	if _ready or not OS.has_feature("web"):
		_ready = true
		return
	_ready = true
	# Concatenated rather than formatted: the script uses the remainder
	# operator, and GDScript's % would try to read that as a placeholder.
	JavaScriptBridge.eval(SCRIPT.replace("STICKY", str(STICKY_MS)), true)


## The page's half, kept as a constant so tests/test_wheel_kind.py can run
## it in node against each device's events.
const SCRIPT := """
	(function () {
		if (window.__bwWheel) { return; }
		var NOTCH = 4.000244140625;
		var state = { trackpad: 0, pinch: 0, seen: 0, size: 1 };
		window.__bwWheel = state;
		// A whole number of a Mac's notches, as Chrome and Safari give one.
		function macNotch(d) {
			var n = Math.abs(d) / NOTCH;
			return n >= 1 && Math.abs(n - Math.round(n)) < 1e-6;
		}
		window.__bwWheelRead = function (e, now) {
			state.pinch = e.ctrlKey ? 1 : 0;
			var dx = e.deltaX || 0;
			var dy = e.deltaY || 0;
			// Shift turns a mouse's wheel sideways in Chrome and Safari.
			var along = (e.shiftKey && dy === 0) ? dx : dy;
			var across = (e.shiftKey && dy === 0) ? 0 : dx;
			if (e.deltaMode !== 0) {
				// Lines or pages: a wheel, three lines a notch.
				state.trackpad = 0;
				state.seen = 0;
				state.size = e.deltaMode === 1 ? Math.abs(along) / 3 : Math.abs(along);
				return;
			}
			var whole = macNotch(along) || along % 1 === 0;
			var fine = !e.ctrlKey && (across !== 0
				|| (along !== 0 && Math.abs(along) < 4)
				|| !whole);
			if (fine) { state.seen = now; }
			state.trackpad = (now - state.seen) < STICKY ? 1 : 0;
			if (e.ctrlKey) {
				state.size = Math.abs(along);
			} else if (macNotch(along)) {
				state.size = Math.round(Math.abs(along) / NOTCH);
			} else {
				state.size = Math.abs(along) / 100;
			}
		};
		window.addEventListener('wheel', function (e) {
			window.__bwWheelRead(e, Date.now());
		}, { capture: true, passive: true });
	})();
"""


## What the last wheel event looked like, as a bitfield. Zero on a
## desktop build, where the question does not arise: a pan gesture is a
## trackpad and a wheel is a wheel.
static func last() -> int:
	if not OS.has_feature("web"):
		return 0
	if not _ready:
		install()
	var value: Variant = JavaScriptBridge.eval(
		"window.__bwWheel ? (window.__bwWheel.trackpad | "
		+ "(window.__bwWheel.pinch << 1)) : 0", true)
	return int(value) if value != null else 0


## How far the last wheel event went: notches for a wheel (a Mac's notch,
## a hundred pixels, three lines), the pinch's pixels for a pinch. One on a
## desktop build, where each wheel click is a notch.
static func size() -> float:
	if not OS.has_feature("web"):
		return 1.0
	if not _ready:
		install()
	var value: Variant = JavaScriptBridge.eval(
		"window.__bwWheel ? window.__bwWheel.size : 1", true)
	return float(value) if value != null else 1.0


## The zoom a wheel event asks for, as a factor of the distance (under one
## comes nearer): [param step] a notch, as far as it went. A pinch by its
## pixels, as a browser makes a pinch's scale of them (2 to the fiftieth of
## each, d3's reading), never more than two steps an event so a mouse's
## ctrl-notch is not a leap. A wheel by its notches, at most three an event.
static func zoom_factor(kind: int, nearer: bool, how_far: float, step: float) -> float:
	var steps: float
	if kind & PINCH:
		steps = clampf(how_far * 0.02 * log(2.0) / log(step), 0.0, 2.0)
	else:
		steps = clampf(how_far, 0.0, 3.0)
	return pow(step, -steps if nearer else steps)
