## The browser tab a booklet is drawn into (BookletOut), opened as
## Instructions is pressed.
##
## Apart from BookletMaker, which the first screen reaches through Later:
## the tab is opened inside the press, and asking BookletMaker to open it
## compiled the maker there first: 180 ms of a browser's own work before
## the press's bar was drawn (a preview at load 6, bookletbar, 2026-11-02).
class_name BookletTab
extends RefCounted


## In a browser: open the tab the booklet will be shown in, now, while
## the click that asked for it still counts as a click. A page may only
## open a window in answer to one, and the pictures take seconds.
static func open() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		window.brickworksBooklet = window.open('', '_blank');
		if (window.brickworksBooklet) {
			window.brickworksBooklet.document.write(
				'<title>Building instructions</title>' +
				'<p style="font:16px system-ui,sans-serif;margin:40px">' +
				'Drawing your building instructions&hellip;</p>' +
				'<p id="working" style="font:14px system-ui,sans-serif;margin:0 40px;color:#555"></p>');
		}
	""", true)


## In a browser: the booklet drawn into a frame of the app's own page, out of
## sight, in place of a tab (uxaudit5 #1: Print left the app for a tab with
## its own bar, type and mark). The Booklet's Print prints the frame
## ([method print_frame]) and Save as PDF reads it, as each read the tab; the
## last one is kept for that until the next is drawn. Not a click's to open,
## so drawn whenever asked.
static func open_frame() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		(() => {
			const old = document.getElementById('bw-booklet-frame');
			if (old) old.remove();
			const frame = document.createElement('iframe');
			frame.id = 'bw-booklet-frame';
			frame.title = 'Building instructions';
			frame.setAttribute('aria-hidden', 'true');
			frame.tabIndex = -1;
			frame.style.cssText = 'position:fixed;left:-20000px;top:0;width:1200px;height:900px;' +
				'border:0;opacity:0;pointer-events:none;';
			document.body.appendChild(frame);
			window.brickworksBooklet = frame.contentWindow;
		})();
	""", true)


## Whether the page asks for the booklet in a tab of its own, as the
## Booklet's More › Open in a new tab does: a browser check that reads the
## booklet's tab sets window.brickworksBookletTab, as that row would.
static func tab_asked() -> bool:
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("window.brickworksBookletTab === true", true))


## Whether the booklet drawn last is in the app's own frame ([method open_frame]).
static func in_frame() -> bool:
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("!!document.getElementById('bw-booklet-frame')", true))


## The browser's print of the booklet in the app's frame, once its pictures
## are in: the printer's dialog over the app, the app's tab still the one.
static func print_frame() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		(() => {
			const frame = document.getElementById('bw-booklet-frame');
			const win = frame && frame.contentWindow;
			if (!win) return;
			const go = () => { try { win.focus(); win.print(); } catch (e) {} };
			if (win.document.readyState === 'complete') setTimeout(go, 50);
			else win.addEventListener('load', go, { once: true });
		})();
	""", true)


## The browser's print of the booklet drawn into the tab opened for it
## ([method open]), once it is whole (BookletOut.finish keeps the tab as
## window.brickworksBookletPrinted): Print, pressed in the window, ends at the
## printer's dialog over its pages.
static func print_tab() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		(() => {
			const tab = window.brickworksBookletPrinted;
			if (!tab || tab.closed) return;
			const go = () => { try { tab.focus(); tab.print(); } catch (e) {} };
			if (tab.document.readyState === 'complete') setTimeout(go, 50);
			else tab.addEventListener('load', go, { once: true });
		})();
	""", true)


## Say in the tab opened for the booklet how it is going: that tab is in
## front while the booklet is drawn, and it said only "Drawing your
## building instructions…" for as long as that took.
static func tell(line: String) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		(() => {
			const tab = window.brickworksBooklet;
			const said = tab && !tab.closed && tab.document.getElementById('working');
			if (said) said.textContent = %s;
		})();
	""" % JSON.stringify(line), true)


## Whether the tab opened for the booklet is there, in a browser.
static func is_open() -> bool:
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval(
		"!!(window.brickworksBooklet && !window.brickworksBooklet.closed)", true))


## Close the tab opened for a booklet that was stopped or came to nothing.
static func close() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		if (window.brickworksBooklet && !window.brickworksBooklet.closed) window.brickworksBooklet.close();
		window.brickworksBooklet = null;
		const frame = document.getElementById('bw-booklet-frame');
		if (frame) frame.remove();
	""", true)
