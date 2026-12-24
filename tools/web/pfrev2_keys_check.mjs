// pfrev2_keys_check.mjs SHELL : the page's phone keyboard bridge
// (window.brickworksKeyboard, src/boot/shell.html) run as written, beside
// the app's half played as WebKeyboard plays it (src/ui/web_keyboard.gd:
// what the page says is taken in the app's next frame, in order, and what
// it said before a key it handed to the canvas when the engine hears that
// key, at the frame's start; a field that takes the focus is shown to the
// page). Do the letters typed between a tap on a field and the app's next
// frame reach the field, and only it? Does Enter pressed at once after the
// last letter submit it (K2)?
//   node tools/web/pfrev2_keys_check.mjs src/boot/shell.html
// Pure node, no browser, no packages. Exit 1 on any case that fails.
//
// pfrev2 L3 (2026-11-30): told as typed, they reached the app after its
// show() had filled the element with the field's old words: the field held
// the letters and the element the old words, and the next key made the
// field that one key. Typed while moving from one field to the next, they
// went to the field being left.
import { readFileSync } from "node:fs";

const shell = readFileSync(process.argv[2], "utf8");
const from = shell.indexOf("window.brickworksKeyboard = (function () {");
const end = shell.indexOf("\n\t})();", from) + "\n\t})();".length;
if (from < 0 || end < from) { console.log("keyboard code not found"); process.exit(2); }
const code = shell.slice(from, end);

// -- A page as small as the bridge needs ------------------------------------
function makePage() {
	const doc = { activeElement: null, body: null };
	class El {
		constructor(tag) {
			this.tagName = tag.toUpperCase();
			this.value = "";
			this.selectionStart = 0;
			this.selectionEnd = 0;
			this.type = tag === "input" ? "text" : "";
			this.on = {};
			this.classList = { contains: () => false };
		}
		setAttribute() {}
		addEventListener(kind, fn) { (this.on[kind] = this.on[kind] || []).push(fn); }
		fire(kind, event = {}) {
			let stopped = false;
			event.stopImmediatePropagation = () => { stopped = true; };
			for (const fn of this.on[kind] || []) { if (stopped) break; fn(event); }
		}
		appendChild() {}
		focus() {
			if (doc.activeElement === this) return;
			const was = doc.activeElement;
			doc.activeElement = this;
			if (was && was !== this) was.fire("blur", { relatedTarget: this });
		}
		blur() {
			if (doc.activeElement !== this) return;
			doc.activeElement = doc.body;
			this.fire("blur", { relatedTarget: null });
		}
		setSelectionRange(a, b) { this.selectionStart = a; this.selectionEnd = b; }
		dispatchEvent(event) { this.fire(event.type, event); return true; }
	}
	class Key { constructor(type, init) { Object.assign(this, init); this.type = type; } }
	doc.body = new El("body");
	doc.createElement = (tag) => new El(tag);
	doc.querySelectorAll = () => [];
	const canvas = new El("canvas");
	doc.activeElement = canvas;
	const listeners = {};
	const win = {
		innerHeight: 800, scrollX: 0, scrollY: 0, scrollTo() {},
		addEventListener(kind, fn) { (listeners[kind] = listeners[kind] || []).push(fn); },
	};
	class Observer { observe() {} }
	new Function("window", "document", "canvas", "finger", "HTMLElement", "MutationObserver", "performance",
		"KeyboardEvent", code)(win, doc, canvas, true, El, Observer, { now: () => Date.now() + 1 }, Key);
	const bridge = win.brickworksKeyboard;
	bridge.fields({ fields: [[0, 0, 400, 400, 0]], windows: [] });
	return {
		win, doc, canvas, bridge,
		// A finger's tap on a field: touchstart, then touchend on the canvas.
		tap() {
			const t = { clientX: 100, clientY: 100 };
			for (const fn of listeners.touchstart || []) fn({ changedTouches: [t], touches: [t] });
			for (const fn of listeners.touchend || []) fn({ changedTouches: [t], touches: [], target: canvas });
		},
		// Letters typed on the keyboard into the element with the focus.
		type(letters) {
			for (const ch of letters) {
				const el = doc.activeElement;
				const v = el.value;
				el.value = v.slice(0, el.selectionStart) + ch + v.slice(el.selectionEnd);
				el.selectionStart = el.selectionEnd = el.selectionStart + 1;
				el.fire("input");
			}
		},
		// A key pressed on the keyboard (Enter, Escape...) in the element with the focus.
		press(key) {
			const el = doc.activeElement;
			const down = { key, code: key, keyCode: 0, which: 0, repeat: false, ctrlKey: false, shiftKey: false,
				altKey: false, metaKey: false, preventDefault() {} };
			el.fire("keydown", down);
			el.fire("keyup", { ...down });
		},
		element() { return doc.activeElement; },
	};
}

// -- The app's half, as WebKeyboard has it ---------------------------------
function makeApp(page) {
	const app = { fields: {}, focused: null, shown: null, told: null, heard: [], keys: [], submitted: [] };
	page.win.brickworksKeysHeard = (...args) => { app.heard.push(args); };
	// The keys handed to the canvas, which the engine hears at the start of its next frame.
	page.canvas.addEventListener("keydown", (event) => { app.keys.push(event.key); });
	const spec = (f) => ({ text: f.text, from: f.from, to: f.to, kind: "text", lines: false });
	function show(f) { app.told = spec(f); page.bridge.show(app.told); }
	function take(said) {
		const f = app.shown ? app.fields[app.shown] : null;
		if (said[0] === "text" && f) {
			f.text = said[1]; f.from = said[2]; f.to = said[3];
			app.told = spec(f);
		} else if (said[0] === "primed" && app.focused) {
			app.shown = app.focused;
			show(app.fields[app.focused]);
		} else if (said[0] === "gone") app.shown = null;
	}
	// One frame: the touch the engine heard first (the field tapped takes
	// the focus, the name selecting its words), then what the page said, in
	// order (a word said while one is taken is taken in the same loop, as
	// GDScript's for over an Array re-reads its size), then the field shown.
	app.frame = function (tapped) {
		if (tapped) {
			app.focused = tapped;
			const f = app.fields[tapped];
			if (f.selectAll) { f.from = 0; f.to = f.text.length; } else { f.from = f.to = f.text.length; }
		}
		// The keys the page handed over, as the engine hears them, each first taking what the page
		// said before it handed that key over (WebKeyboard._key_in); Enter submits the field.
		for (const key of app.keys) {
			const upto = app.heard.findIndex((said) => said[0] === "key");
			if (upto >= 0) {
				for (const said of app.heard.slice(0, upto)) take(said);
				app.heard = app.heard.slice(upto + 1);
			}
			const f = app.shown ? app.fields[app.shown] : null;
			if (key === "Enter" && f) app.submitted.push(f.text);
		}
		app.keys = [];
		for (let n = 0; n < app.heard.length; n++) take(app.heard[n]);
		app.heard = [];
		const target = app.focused;
		if (target !== app.shown) {
			app.shown = target;
			if (target) show(app.fields[target]);
		} else if (target) {
			const now = spec(app.fields[target]);
			if (JSON.stringify(now) !== JSON.stringify(app.told)) { app.told = now; page.bridge.sync(now); }
		}
	};
	return app;
}

const rows = [];
function check(name, ok, detail) {
	rows.push({ name, ok });
	console.log(`${ok ? "ok  " : "FAIL"} ${name}: ${JSON.stringify(detail)}`);
}

// K1: a tap on the model's name (its words selected by the tap) and typing
// at once, before the app's next frame; then a key more.
{
	const page = makePage();
	const app = makeApp(page);
	app.fields.name = { text: "Car", from: 0, to: 0, selectAll: true };
	page.tap();
	page.type("Quick");
	app.frame("name");
	app.frame();
	const mid = { field: app.fields.name.text, element: page.element().value };
	page.type("X");
	app.frame();
	app.frame();
	const after = { field: app.fields.name.text, element: page.element().value };
	check("K1 tap on the name and type at once: every letter, over the name's selected words",
		mid.field === "Quick" && after.field === "QuickX" && after.element === "QuickX", { mid, after });
}

// K1b: the same with the app's frame between the tap and the letters.
{
	const page = makePage();
	const app = makeApp(page);
	app.fields.name = { text: "Car", from: 0, to: 0, selectAll: true };
	page.tap();
	app.frame("name");
	page.type("Slow");
	app.frame();
	const got = { field: app.fields.name.text, element: page.element().value };
	check("K1b tap, a frame, then type", got.field === "Slow" && got.element === "Slow", got);
}

// From one field to the next: the search typed in, the name tapped and
// letters typed before the app's frame moved the focus.
{
	const page = makePage();
	const app = makeApp(page);
	app.fields.search = { text: "", from: 0, to: 0 };
	app.fields.name = { text: "Car", from: 0, to: 0, selectAll: true };
	page.tap();
	app.frame("search");
	page.type("brick");
	app.frame();
	page.tap();
	page.type("Ab");
	app.frame("name");
	app.frame();
	const got = { search: app.fields.search.text, name: app.fields.name.text, element: page.element().value };
	check("letters typed while moving to the next field are the next field's alone",
		got.search === "brick" && got.name === "Ab" && got.element === "Ab", got);
}

// The field being typed in tapped again (to move its caret) and a letter
// typed at once: the field's own words, the letter in.
{
	const page = makePage();
	const app = makeApp(page);
	app.fields.search = { text: "", from: 0, to: 0 };
	page.tap();
	app.frame("search");
	page.type("2x4");
	app.frame();
	page.tap();
	page.type("s");
	app.frame();
	app.frame();
	const got = { search: app.fields.search.text, element: page.element().value };
	check("the field tapped again and a letter typed at once", got.search === "2x4s" && got.element === "2x4s", got);
}

// K2 (lastletter, 2026-12-24): the last letter typed and Enter pressed before the app's next frame,
// as a quick typist on a slow phone does: Enter submits every letter. Before the page said "key" in
// line with the words, the engine's Enter came ahead of the "e" and Save as named the model "Walk s".
{
	const page = makePage();
	const app = makeApp(page);
	app.fields.name = { text: "", from: 0, to: 0 };
	page.tap();
	app.frame("name");
	page.type("Walk s");
	app.frame();
	page.type("e");
	page.press("Enter");
	app.frame();
	app.frame();
	const got = { submitted: app.submitted, field: app.fields.name.text };
	check("K2 the last letter and Enter before the app's next frame: Enter submits every letter",
		JSON.stringify(got.submitted) === JSON.stringify(["Walk se"]), got);
}

const failed = rows.filter((r) => !r.ok).length;
console.log(`${failed} of ${rows.length} cases fail`);
process.exit(failed ? 1 : 0);
