// The download page (dlpage, 2026-12-19): one button for this computer's
// own system where a release offers it, the studio in the browser where it
// does not, with one line saying why; every system one press away under it,
// each with what it needs and its files or Coming soon; then how to start
// each, every file's checksum, and what is new.
//
// /releases.json says which systems are offered ("offered", written by
// tools/release.py publish from the systems a release is published for); a
// system it does not name is never offered a file here, whatever the
// release holds, and is told its build is coming. So the page moves from
// Linux alone to macOS and Windows too with that one file, and no edit to
// web/download.html: everything that depends on it is drawn here.
//
// /releases.json is written by tools/release.py publish from what GitHub
// holds after the upload, and every url in it is pinned to its release, so
// the version, size and SHA-256 shown are those of the file the button
// fetches. Same origin on purpose: the site's content security policy lets a
// page connect only to itself and a short list of others, and GitHub's API is
// not on it.
//
// The desktop app is free (docs/PLANS.md, 2026-11-02): every link is the
// file's public address, asked of nobody, with no sign-in and no plan.
//
// Its words are said in the page's language (/de/download...:
// tools/site_lang.py, web/theme.js brickworksLang), its sizes and dates as
// that language writes them.
//
// Drawn before the first paint (dlflash, 2026-12-20): the main button was
// decided only once /releases.json came, a round trip after the page was
// drawn, so a Linux visitor saw Open the studio swap to Download for Linux.
// Now the page's head runs this script (render-blocking, beside site.css),
// which tells the system from the user agent and platform at once, and the
// page carries the list as of its build (#releases-built, tools/offered.py
// download_page) and, in a copy, these words in its language, and this
// draws the page from them as the parser reads it, before anything is
// painted (draw, below). Then /releases.json is asked, once the page
// has loaded, for a release published since the build, and the browser's
// architecture hint for the Mac's chip and Linux on Arm: each draws again
// only if it changes anything.
(function () {
  "use strict";

  const LANG = window.brickworksLang || { code: "en", locale: "en-US",
    say: (words, values = {}) => words.replace(/\{(\w+)\}/g, (all, name) => (name in values ? String(values[name]) : all)) };
  // The list as of the build, and a copy's words for this script, until its
  // /<code>/words.js has come.
  const BUILT = (() => {
    try {
      return JSON.parse(document.getElementById("releases-built")?.textContent || "null");
    } catch {
      return null;
    }
  })();
  const OWN = (BUILT && BUILT.words) || {};
  const say = (words, values) => LANG.say(globalThis.brickworksWords?.[LANG.code] ? words : (OWN[words] ?? words), values);

  // As the page lists them, by how many people use each.
  const SYSTEMS = ["windows", "macos", "linux"];
  const NAMES = { windows: "Windows", macos: "macOS", linux: "Linux" };
  // Each system's packages, the one offered first first (docs/DISTRIBUTION.md).
  const PREFER = { linux: ["AppImage", "deb", "tar.xz"], macos: ["dmg", "zip"], windows: ["installer", "zip"] };

  // What this device is, as far as a page can tell:
  //   os: "windows", "macos" or "linux" (an Intel or AMD PC), a system with a
  //   build; "linux-arm" and "chromeos", computers with none; "phone" and
  //   "tablet", where no desktop app runs; or "" when nothing tells.
  //   chip, on a Mac: "apple" or "intel" where the browser says
  //   (userAgentData's architecture: Chrome and Edge), else "". One universal
  //   disk image serves both, so it only changes the words.
  // An iPad says it is a Mac and gives itself away by its touch screen.
  // At once, from what the browser says without being asked: the first
  // frame's system. The architecture hint is asked after (refine).
  function guess() {
    const ua = navigator.userAgent || "";
    const data = navigator.userAgentData;
    const platform = ((data && data.platform) || navigator.platform || "").toLowerCase();
    const mac = platform.startsWith("mac") || /macintosh|mac os x/i.test(ua);
    if (/iphone|ipod/i.test(ua)) return { os: "phone" };
    if (/ipad/i.test(ua) || (mac && navigator.maxTouchPoints > 1)) return { os: "tablet" };
    if (/android/i.test(ua) || platform === "android") {
      return { os: (data ? data.mobile : /mobile/i.test(ua)) ? "phone" : "tablet" };
    }
    if (data && data.mobile) return { os: "phone" };
    if (/\bcros\b/i.test(ua) || /chrome ?os/.test(platform)) return { os: "chromeos" };
    if (platform.startsWith("win") || /windows/i.test(ua)) return { os: "windows" };
    if (mac) return { os: "macos", chip: "" };
    if (/linux|x11/.test(platform) || /linux|x11/i.test(ua)) {
      // The Linux build is for x86 PCs. Chrome says x86_64 in its user agent
      // whatever the machine; navigator.platform still tells, and the hint.
      return { os: /arm|aarch64/i.test(navigator.platform || "") ? "linux-arm" : "linux" };
    }
    return { os: "" };
  }

  // [device] as the browser's architecture hint has it (Chrome and Edge):
  // the Mac's chip, and Linux on Arm where navigator.platform hid it.
  async function refine(device) {
    const data = navigator.userAgentData;
    if (!data || typeof data.getHighEntropyValues !== "function") return device;
    let arch = "";
    try {
      arch = String((await data.getHighEntropyValues(["architecture"])).architecture || "").toLowerCase();
    } catch {
      return device;
    }
    if (device.os === "macos") return { os: "macos", chip: arch === "arm" ? "apple" : arch === "x86" ? "intel" : "" };
    if (arch && (device.os === "linux" || device.os === "linux-arm")) return { os: arch === "arm" ? "linux-arm" : "linux" };
    return device;
  }

  function megabytes(bytes) {
    const digits = bytes >= 1e9 || bytes < 1e8 ? 1 : 0;
    const said = (n) => n.toLocaleString(LANG.locale, { minimumFractionDigits: digits, maximumFractionDigits: digits });
    return bytes >= 1e9 ? said(bytes / 1e9) + " GB" : said(bytes / 1e6) + " MB";
  }

  // "2026-10-10" is a date, not an instant: read as one it would be midnight
  // UTC and show as the 9th everywhere west of Greenwich.
  function day(iso) {
    const [y, m, d] = iso.split("-").map(Number);
    return new Date(y, m - 1, d).toLocaleDateString(LANG.code === "en" ? undefined : LANG.locale, { dateStyle: "long" });
  }

  function el(tag, attrs, ...children) {
    const node = document.createElement(tag);
    for (const [key, value] of Object.entries(attrs || {})) {
      if (key === "text") node.textContent = value;
      else node.setAttribute(key, value);
    }
    for (const child of children) if (child) node.append(child);
    return node;
  }

  // The sprite's download arrow, as the page's own buttons draw it.
  function arrow() {
    const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
    svg.setAttribute("class", "icon");
    svg.setAttribute("aria-hidden", "true");
    svg.setAttribute("focusable", "false");
    const use = document.createElementNS("http://www.w3.org/2000/svg", "use");
    use.setAttribute("href", "/icons.svg#download");
    svg.append(use);
    return svg;
  }

  // A command and its Copy. Where the clipboard is refused, the command is
  // selected instead, for the keyboard's copy.
  function copyRow(command) {
    return el("div", { class: "copy-row" }, el("code", { class: "cmd", text: command }),
      el("button", { type: "button", class: "cta ghost small", "data-copy": "", text: say("Copy") }));
  }

  document.addEventListener("click", async (event) => {
    const button = event.target.closest("[data-copy]");
    if (!button) return;
    const code = button.parentElement.querySelector("code");
    try {
      await navigator.clipboard.writeText(code.textContent);
      button.textContent = say("Copied");
    } catch {
      getSelection().selectAllChildren(code);
      button.textContent = say("Selected");
    }
    setTimeout(() => { button.textContent = say("Copy"); }, 1600);
  });

  // A command that checks a file is the one published, in the terminal its
  // system has: it prints OK, or True in PowerShell.
  function checkCommand(file) {
    if (file.os === "windows") {
      return "(Get-FileHash \"$HOME\\Downloads\\" + file.name + "\").Hash -eq \"" + file.sha256 + "\"";
    }
    const tool = file.os === "macos" ? "shasum -a 256 -c" : "sha256sum -c";
    return "cd ~/Downloads && echo \"" + file.sha256 + "  " + file.name + "\" | " + tool;
  }

  // What a file is, in a word: AppImage, .deb, Installer.
  function kindOf(file) {
    if (file.kind === "installer") return say("Installer");
    return file.kind === "AppImage" ? "AppImage" : "." + file.kind;
  }

  // "A, B and C" in the page's language.
  function listed(names) {
    return names.length > 1 ? say("{some} and {last}", { some: names.slice(0, -1).join(", "), last: names[names.length - 1] })
      : names[0] || "";
  }

  // Why the button is the studio here, in a line; "" where it needs none.
  function why(device, out, known) {
    const studio = say("Until then, the studio runs in your browser, with nothing to install.");
    switch (device.os) {
      case "phone": return say("The desktop app is for computers. On this phone, the studio runs in your browser.");
      case "tablet": return say("The desktop app is for computers. On this tablet, the studio runs in your browser.");
      case "chromeos": return say("There is no desktop app for ChromeOS. On this Chromebook, the studio runs in your browser.");
      case "linux-arm": return say("The Linux app is for Intel and AMD, not Arm, for now. Here, the studio runs in your browser.");
      default: break;
    }
    if (!known) return "";
    if (!NAMES[device.os]) {
      return out.length ? say("Choose your system below, or open the studio in your browser.")
        : say("The desktop app is on its way.") + " " + studio;
    }
    if (device.os === "linux") return say("For Linux, it is on its way.") + " " + studio;
    // The button under it says the rest: Open the studio.
    return device.chip === "apple" ? say("For your Mac with Apple silicon, it is coming soon, signed so it opens without a warning.")
      : device.chip === "intel" ? say("For your Mac with Intel, it is coming soon, signed so it opens without a warning.")
        : say("For {system}, it is coming soon, signed so it opens without a warning.", { system: NAMES[device.os] });
  }

  // The page with what /releases.json says ([manifest], or null before it or
  // without it): [device], from detect().
  function render(device, manifest) {
    const known = !!manifest;
    const offered = new Set(((manifest && manifest.offered) || []).filter((os) => NAMES[os]));
    const release = manifest && (manifest.releases || []).find((r) => r.version === manifest.latest);
    const files = release ? (release.files || []).filter((f) => offered.has(f.os)) : [];
    const rank = (os, file) => (PREFER[os].indexOf(file.kind) + 1 || 99);
    const byOs = (os) => files.filter((f) => f.os === os).sort((a, b) => rank(os, a) - rank(os, b));
    // The systems this release gives a file to.
    const out = SYSTEMS.filter((os) => byOs(os).length);

    // Free, then which systems are out and which soon.
    const soon = SYSTEMS.filter((os) => !out.includes(os));
    const state = [say("Free")];
    if (known && !soon.length) state.push(listed(out.map((os) => NAMES[os])));
    else if (known && out.length) {
      state.push(say("{systems} now", { systems: listed(out.map((os) => NAMES[os])) }),
        say("{systems} soon", { systems: listed(soon.map((os) => NAMES[os])) }));
    } else if (known) state.push(say("Coming soon"));
    document.getElementById("state").textContent = state.join(" · ");

    // The first screen: this system's file, or the studio and why. ?os=
    // first, so any offered system's offer can be linked to and tested.
    const asked = new URLSearchParams(location.search).get("os");
    const shown = out.includes(asked) ? asked : out.includes(device.os) ? device.os : "";
    const button = document.getElementById("offer-button");
    const web = document.getElementById("web-app");
    const meta = document.getElementById("offer-meta");
    const others = document.getElementById("others");
    const reason = document.getElementById("why");
    document.documentElement.dataset.os = shown || "none";
    button.hidden = !shown;
    web.hidden = !!shown;
    meta.hidden = !shown;
    if (shown) {
      const pick = byOs(shown)[0];
      button.href = pick.url;
      button.dataset.name = pick.name;
      button.querySelector("span").textContent = say("Download for {system}", { system: NAMES[shown] });
      const chip = shown === "macos" && device.os === "macos" ? device.chip : "";
      meta.textContent = [say("Version {version}", { version: release.version }),
        kindOf(pick) + (chip === "apple" ? " " + say("for Apple silicon") : chip === "intel" ? " " + say("for Intel") : ""),
        megabytes(pick.size)].join(" · ");
    }
    const line = shown ? "" : why(device, out, known);
    reason.querySelector("p").textContent = line;
    reason.hidden = !line;
    // The other systems, one press away: the cards under the first screen.
    const elsewhere = out.filter((os) => os !== shown && os !== device.os);
    if (shown) {
      others.replaceChildren(el("a", { href: "#systems", text: say("Other files and systems") }));
    } else if (elsewhere.length) {
      others.replaceChildren(say("Also for: "), ...elsewhere.map((os) => el("a", { href: "#" + os, "data-os": os, text: NAMES[os] })));
    }
    others.hidden = !shown && !elsewhere.length;

    // The rest once the whole of <main> is read (its footer is after it).
    if (!document.querySelector(".site-foot")) return;

    // Every system: what it needs, its files or Coming soon, and which is this.
    const linux = files.find((f) => f.os === "linux" && f.glibc) || byOs("linux")[0];
    const mac = files.find((f) => f.os === "macos" && f.min_macos && f.min_macos.x86_64);
    for (const card of document.querySelectorAll(".platform")) {
      const os = card.dataset.os;
      const own = byOs(os);
      card.querySelector("[data-here]").hidden = os !== device.os;
      card.querySelector("[data-soon]").hidden = !known || own.length > 0;
      const list = card.querySelector("[data-files]");
      list.replaceChildren(...own.map((file) => el("a", { class: "cta ghost small wide", href: file.url, "data-name": file.name },
        arrow(), el("span", { text: kindOf(file) }), el("small", { text: megabytes(file.size) }))));
      list.hidden = !own.length;
      const needs = card.querySelector("[data-needs]");
      if (os === "linux" && linux && linux.glibc) {
        needs.textContent = say("64-bit Intel or AMD, glibc {glibc} or newer", { glibc: linux.glibc });
      } else if (os === "macos" && mac) {
        needs.textContent = say("macOS {version} or later, Apple silicon or Intel", { version: mac.min_macos.x86_64 });
      }
    }

    // How to start each, its checksums, and who has a copy: folded under them.
    const more = document.getElementById("more");
    more.hidden = !out.length;
    if (!out.length) return;
    const order = [shown, device.os, ...SYSTEMS].filter((os, i, all) => out.includes(os) && all.indexOf(os) === i);
    const steps = document.querySelector("#steps > div");
    // Drawn again for a release since the build: each system's as it is now.
    for (const block of steps.querySelectorAll("[data-steps]")) block.hidden = !out.includes(block.dataset.steps);
    for (const os of [...order].reverse()) steps.prepend(steps.querySelector(`[data-steps="${os}"]`));
    for (const heading of steps.querySelectorAll("[data-of]")) heading.hidden = out.length < 2;

    // What Linux needs in full, measured from the packages: the tar.xz is the
    // same program as the AppImage, and a tarball is measured without mounting.
    const need = document.querySelector('[data-need="linux"]');
    if (need && linux) {
      need.textContent = (linux.glibc
        ? say("Needs 64-bit Linux on an x86 PC with glibc {glibc} or newer", { glibc: linux.glibc })
        : say("Needs 64-bit Linux on an x86 PC"))
        + say(", a graphics driver with Vulkan or OpenGL 3.3")
        + (linux.unpacked ? say(", and {size} of disk", { size: megabytes(linux.unpacked) }) : "") + ".";
    }
    // Commands with the real file names in them.
    const appImage = byOs("linux").find((f) => f.kind === "AppImage");
    const tar = byOs("linux").find((f) => f.kind === "tar.xz");
    const deb = byOs("linux").find((f) => f.kind === "deb");
    for (const part of document.querySelectorAll("[data-has]")) {
      part.hidden = !files.some((f) => f.os === "linux" && f.kind === part.dataset.has);
    }
    if (deb) {
      document.querySelector('[data-cmd="linux-deb"]').textContent = "cd ~/Downloads && sudo apt install ./" + deb.name;
      const link = document.getElementById("linux-deb");
      link.href = deb.url;
      link.textContent = ".deb (" + megabytes(deb.size) + ")";
    }
    if (appImage) {
      document.querySelector('[data-cmd="linux-appimage"]').textContent =
        "chmod +x " + appImage.name + " && ./" + appImage.name;
    }
    if (tar) {
      document.querySelector('[data-cmd="linux-tar"]').textContent =
        "tar -xf " + tar.name + " && ./" + tar.name.replace(/\.tar\.xz$/, "") + "/brickworks.x86_64";
      const link = document.getElementById("linux-tar");
      link.href = tar.url;
      link.textContent = ".tar.xz (" + megabytes(tar.size) + ")";
    }
    if (release.page) document.getElementById("release-link").href = release.page;
    document.getElementById("verify-how").textContent = out.includes("windows")
      ? say("In a terminal, this checks each file is the one published. It should print OK, or True in PowerShell.")
      : say("In a terminal, this checks each file is the one published. It should print OK.");
    document.getElementById("sums").replaceChildren(...order.flatMap((os) => byOs(os)).flatMap((file) => [
      el("p", { class: "note file" }, el("a", { href: file.url, text: file.name }), " · " + megabytes(file.size)),
      copyRow(checkCommand(file)),
    ]));

    // Every installed copy is told of a release for every system. One for
    // some systems ("in_feed": false, publish --systems) is told only to
    // copies of 0.20.0 and later, which read their own system's entry in
    // the feed (src/net/updates.gd for_system); one from before reads only
    // the top and is replaced by downloading over it. Said folded, to those
    // who have a copy of a system it is for (uxaudit14 #8); a copy of
    // another system is told nothing new, and keeps itself up to date. A
    // device no build runs on (a phone, a Chromebook) has no copy to tell.
    const fed = release.in_feed !== false || !out.includes(shown || device.os);
    const copy = !!NAMES[shown || device.os];
    for (const note of document.querySelectorAll("[data-fed]")) {
      note.hidden = !copy || note.dataset.fed !== (fed ? "yes" : "no");
    }

    // What is new: the lines written for this release, or else the first
    // sentences of its summary. Never another release's lines, and never
    // the summary's English on a page in another language.
    document.getElementById("notes-h").textContent = say("New in {version}", { version: release.version });
    const written = document.querySelector('[data-highlights="' + release.version + '"]');
    for (const lines of document.querySelectorAll("[data-highlights]")) lines.hidden = lines !== written;
    const list = document.getElementById("notes-list");
    list.hidden = true;
    if (!written && LANG.code === "en") {
      const sentences = (release.summary || "").split(/(?<=[.!?])\s+(?=[A-Z])/).filter(Boolean);
      list.replaceChildren(...sentences.slice(0, 4).map((s) => el("li", { text: s })));
      list.hidden = !sentences.length;
    }
    document.getElementById("notes-date").textContent = say("Released {date}", { date: day(release.date) }) + " · ";
    // The site's own changelog, at this release, in the page's language.
    document.getElementById("notes-link").href = `${LANG.code === "en" ? "" : `/${LANG.code}`}/changelog#v${release.version}`;
    document.getElementById("notes").hidden = false;
  }

  // The system on <html> before the body is read (data-device, data-chip).
  let device = guess();
  let manifest = BUILT;
  const root = document.documentElement;
  function mark() {
    root.dataset.device = device.os || "other";
    if (device.chip) root.dataset.chip = device.chip;
    else delete root.dataset.chip;
  }
  mark();
  // The hint asked at once, while the body is still being read: it is
  // usually told before the page is drawn, so the first frame has the chip.
  let drawn = false;
  refine(device).then((told) => {
    if (told.os === device.os && (told.chip || "") === (device.chip || "")) return;
    device = told;
    mark();
    if (drawn) render(device, manifest);
  });

  // Another list than the one drawn: a release since, or other systems.
  const differs = (fresh, shown) => !shown || fresh.latest !== shown.latest
    || String([...(fresh.offered || [])].sort()) !== String([...(shown.offered || [])].sort());

  // Asked once the page is whole, and after its own load when it carries
  // the build's list: a refresh, never ahead of what the page paints with.
  // Served without one (web/ as it is), the studio first until it comes.
  function ask() {
    fetch("/releases.json", { cache: "no-cache" })
      .then((response) => (response.ok ? response.json() : null)).catch(() => null)
      .then((fresh) => {
        if (!fresh || !differs(fresh, manifest)) return;
        manifest = fresh;
        render(device, manifest);
      });
  }

  // Drawn as the parser reads it: the first screen once #others is in the
  // page, the rest once the footer after <main> is. A mutation observer's
  // answer runs at the end of the parser's own task, before the browser may
  // paint, so no frame shows the page undrawn (an inline script after <main>
  // did not do: it waits for site.css, and the frame that stylesheet allows
  // was often painted first). Then the observer lets go.
  let whole = false;
  function draw() {
    if (whole || !document.getElementById("others")) return;
    whole = !!document.querySelector(".site-foot");
    if (drawn && !whole) return;
    drawn = true;
    render(device, manifest);
    if (!whole) return;
    watch.disconnect();
    if (!BUILT || document.readyState === "complete") ask();
    else addEventListener("load", ask, { once: true });
  }
  const watch = new MutationObserver(draw);
  watch.observe(root, { childList: true, subtree: true });
  document.addEventListener("DOMContentLoaded", draw);
  draw();
})();
