// The download page: one button for this computer when its system is
// offered, the studio in the browser where it is not, and what only some
// people need (how to start each file, the checksums) folded away under it.
//
// The owner, 2026-12-13: Linux now, macOS and Windows once they are signed.
// /releases.json says which systems are offered ("offered", written by
// tools/release.py publish from the systems a release is published for);
// a system it does not name is never offered a file here, whatever the
// release holds, and is told its build is coming. A list with no "offered"
// (every one before 0.20.0) offers none: the page was "coming soon" from
// 2026-11-07 to 2026-12-13.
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
(function () {
  "use strict";

  const LANG = window.brickworksLang || { code: "en", locale: "en-US",
    say: (words, values = {}) => words.replace(/\{(\w+)\}/g, (all, name) => (name in values ? String(values[name]) : all)) };
  const say = LANG.say;

  const NAMES = { linux: "Linux", macos: "macOS", windows: "Windows" };
  // Each system's packages, the one offered first first (docs/DISTRIBUTION.md).
  const PREFER = { linux: ["AppImage", "deb", "tar.xz"], macos: ["dmg", "zip"], windows: ["installer", "zip"] };

  // What this device is: a system there is a build for, "mobile" (a phone or
  // a tablet, where none of them runs) or "other" (a computer there is no
  // build for, such as Linux on ARM). An iPad says it is a Mac and gives
  // itself away by having a touch screen.
  function detect() {
    const ua = navigator.userAgent || "";
    const data = navigator.userAgentData;
    const platform = ((data && data.platform) || navigator.platform || "").toLowerCase();
    if ((data && data.mobile) || /android|iphone|ipad|ipod|mobile/i.test(ua)
        || (platform.startsWith("mac") && navigator.maxTouchPoints > 1)) return "mobile";
    if (platform.startsWith("win") || /windows/i.test(ua)) return "windows";
    if (platform.startsWith("mac") || /macintosh|mac os x/i.test(ua)) return "macos";
    if (/linux|x11|cros|chrome os/.test(platform) || /linux|x11|cros/i.test(ua)) {
      // The Linux build is for x86 PCs. Chrome says x86_64 in its user agent
      // whatever the machine; navigator.platform still tells.
      return /arm|aarch64/i.test(navigator.platform || "") ? "other" : "linux";
    }
    return "other";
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

  // A command that checks a file is the one published, and what it prints.
  function checkCommand(file) {
    return "cd ~/Downloads && echo \"" + file.sha256 + "  " + file.name + "\" | sha256sum -c";
  }

  // Which lede is said: where this device's system is offered, what it is;
  // a Mac's and a Windows PC's, that theirs is coming signed; a Linux PC
  // before any Linux release, that it is on its way.
  function pitch(device, offered) {
    if (!NAMES[device]) return device;
    if (offered.has(device)) return "offered";
    return device === "linux" ? "soon" : "signing";
  }
  function sayPitch(which) {
    for (const lede of document.querySelectorAll("[data-pitch]")) lede.hidden = lede.dataset.pitch !== which;
  }

  function render(release, device, offered) {
    const files = (release.files || []).filter((f) => offered.has(f.os));
    const rank = (os, file) => (PREFER[os].indexOf(file.kind) + 1 || 99);
    const byOs = (os) => files.filter((f) => f.os === os).sort((a, b) => rank(os, a) - rank(os, b));
    const button = document.getElementById("offer-button");
    const web = document.getElementById("web-app");
    const meta = document.getElementById("offer-meta");
    const others = document.getElementById("others");
    const more = document.getElementById("more");

    // What it needs, measured from the packages: the tar.xz is the same
    // program as the AppImage, and a tarball is measured without mounting.
    const linux = files.find((f) => f.os === "linux" && f.glibc) || byOs("linux")[0];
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
      part.hidden = !files.some((f) => f.kind === part.dataset.has);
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

    // [os]'s offer, or none: the button primary only on that system itself;
    // from another the studio stays first and the file is a click beside it.
    function show(os) {
      const pick = os ? byOs(os)[0] : null;
      const own = !!pick && os === device;
      document.documentElement.dataset.os = pick ? os : "none";
      sayPitch(own ? "offered" : pitch(device, offered));
      // Every installed copy is told of a release for every system. One for
      // some systems ("in_feed": false, publish --systems) is told only to
      // copies of 0.20.0 and later, which read their own system's entry in
      // the feed (src/net/updates.gd for_system); one from before reads only
      // the top and is replaced by downloading over it. Both said folded,
      // to those who have a copy (uxaudit14 #8).
      const fed = !pick || release.in_feed !== false;
      for (const note of document.querySelectorAll("[data-fed]")) note.hidden = note.dataset.fed !== (fed ? "yes" : "no");
      button.hidden = !pick;
      button.classList.toggle("ghost", !own);
      web.hidden = own;
      meta.hidden = !pick;
      more.hidden = !pick;
      if (pick) {
        button.href = pick.url;
        button.textContent = say("Download for {system}", { system: NAMES[os] });
        button.dataset.name = pick.name;
        // Why it is large beside the studio's few MB (uxaudit14 #8).
        meta.textContent = say("Version {version}", { version: release.version }) + " · " + pick.kind + " · "
          + say("{size}: every part is in it, so it builds offline", { size: megabytes(pick.size) });
        document.getElementById("steps-line").textContent = say("First launch: let the AppImage run as a program.");
        document.getElementById("verify-how").textContent =
          say("In a terminal, this checks each file is the one published. It should print OK.");
        // Every file for this system, its size, and the command that checks it.
        document.getElementById("sums").replaceChildren(...byOs(os).flatMap((file) => [
          el("p", { class: "note file" }, el("a", { href: file.url, text: file.name }), " · " + megabytes(file.size)),
          copyRow(checkCommand(file)),
        ]));
      }
      const rest = Object.keys(NAMES).filter((o) => o !== os && byOs(o).length);
      others.replaceChildren(say("Also for: "), ...rest.flatMap((o, i) => {
        const link = el("a", { href: "?os=" + o, "data-os": o, text: NAMES[o] });
        link.addEventListener("click", (event) => {
          event.preventDefault();
          history.replaceState(null, "", "?os=" + o + location.hash);
          show(o);
        });
        return i ? [" · ", link] : [link];
      }));
      others.hidden = !rest.length;
    }

    // ?os= first, so any offered system's files can be linked to and tested.
    const asked = new URLSearchParams(location.search).get("os");
    show(offered.has(asked) ? asked : offered.has(device) ? device : "");

    // What is new: the lines written for this release, or else the first
    // sentences of its summary. Never another release's lines, and never
    // the summary's English on a page in another language.
    document.getElementById("notes-h").textContent = say("New in {version}", { version: release.version });
    const written = document.querySelector('[data-highlights="' + release.version + '"]');
    if (written) {
      written.hidden = false;
    } else if (LANG.code === "en") {
      const sentences = (release.summary || "").split(/(?<=[.!?])\s+(?=[A-Z])/).filter(Boolean);
      const list = document.getElementById("notes-list");
      list.replaceChildren(...sentences.slice(0, 4).map((s) => el("li", { text: s })));
      list.hidden = !sentences.length;
    }
    document.getElementById("notes-date").textContent = say("Released {date}", { date: day(release.date) }) + " · ";
    // The site's own changelog, at this release, in the page's language.
    document.getElementById("notes-link").href = `${LANG.code === "en" ? "" : `/${LANG.code}`}/changelog#v${release.version}`;
    document.getElementById("notes").hidden = false;
  }

  async function start() {
    const device = detect();
    document.documentElement.dataset.device = device;
    // Said before the list arrives: the studio first everywhere until the
    // list says this system is offered.
    sayPitch(pitch(device, new Set()));
    let manifest;
    try {
      const response = await fetch("/releases.json", { cache: "no-cache" });
      if (!response.ok) throw new Error(String(response.status));
      manifest = await response.json();
    } catch {
      return;
    }
    const offered = new Set((manifest.offered || []).filter((os) => NAMES[os]));
    const release = (manifest.releases || []).find((r) => r.version === manifest.latest);
    if (!release || !offered.size || !(release.files || []).some((f) => offered.has(f.os))) return;
    render(release, device, offered);
  }

  start();
})();
