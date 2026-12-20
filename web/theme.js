// The theme a person chose (System, Light or Dark), set before it is drawn
// (docs/DESIGN_SYSTEM.md "Themes"): kept here, followed by every tab, and on
// the account (web/theme-account.js). [data-theme-choice] buttons choose.
(() => {
  const KEY = "brickworks.theme";
  const BAR = { dark: "#0b0c0e", light: "#fbfbfa" };
  const root = document.documentElement;
  const read = (key) => {
    try {
      return localStorage.getItem(key);
    } catch {
      return null;
    }
  };
  const chosen = () => (read(KEY) === "light" || read(KEY) === "dark" ? read(KEY) : "system");
  const apply = (theme) => {
    if (theme === "system") root.removeAttribute("data-theme");
    else root.setAttribute("data-theme", theme);
    // The browser's bar: each line its own theme's under System.
    for (const bar of document.querySelectorAll('meta[name="theme-color"]')) {
      bar.content = BAR[theme === "system" ? (/light/.test(bar.media) ? "light" : "dark") : theme];
    }
    for (const button of document.querySelectorAll("[data-theme-choice]")) {
      button.setAttribute("aria-pressed", String(button.dataset.themeChoice === theme));
    }
  };
  // quiet: the account's own, not sent back to it.
  const choose = (theme, quiet = false) => {
    try {
      localStorage.setItem(KEY, theme);
    } catch {}
    apply(theme);
    if (!quiet) document.dispatchEvent(new CustomEvent("brickworks:theme", { detail: theme }));
  };
  window.brickworksTheme = { chosen, choose, picked: () => read(KEY) !== null };
  apply(chosen());
  addEventListener("storage", (event) => event.key === KEY && apply(chosen()));
  document.addEventListener("click", (event) => {
    const button = event.target instanceof Element && event.target.closest("[data-theme-choice]");
    if (button) choose(button.dataset.themeChoice);
  });
  const follow = () => import("/theme-account.js").then((account) => account.follow()).catch(() => null);
  addEventListener("brickworks:signed-in", follow);
  document.addEventListener("DOMContentLoaded", () => {
    apply(chosen());
    // An embed's card (/m/<id>/embed) follows the choice and never asks the
    // account: it is somebody else's page's, and may reach nothing else.
    if (read("brickworks.session") && !root.hasAttribute("data-embed")) follow();
  });
})();

// The site's language (src/ui/language.gd): chosen here or in the app, else
// the browser's, else English. An English page gives way to its copy
// (tools/site_lang.py) before it is drawn; links into the app carry it.
(() => {
  const KEY = "brickworks.lang";
  const CODES = ["en", "de", "fr", "es"];
  const root = document.documentElement;
  const kept = () => {
    try {
      const code = localStorage.getItem(KEY);
      return CODES.includes(code) ? code : null;
    } catch {
      return null;
    }
  };
  const browser = () => (navigator.languages || [navigator.language || ""])
    .map((tag) => String(tag).slice(0, 2).toLowerCase()).find((code) => CODES.includes(code)) || null;
  const page = CODES.includes(root.lang.slice(0, 2)) ? root.lang.slice(0, 2) : "en";
  const chosen = () => kept() || browser() || "en";
  // This page's address in [code], where it has a copy; the page not found
  // (data-missing) is the same address in the language (tools/deploy.sh).
  const copyIn = (code) => {
    if (root.hasAttribute("data-missing")) {
      const rest = location.pathname.replace(/^\/(?:de|fr|es)(?=\/|$)/, "") || "/";
      return code === "en" ? rest : `/${code}${rest === "/" ? "" : rest}`;
    }
    const link = document.querySelector(`link[rel="alternate"][hreflang="${code}"]`);
    return link ? new URL(link.href).pathname : null;
  };
  // A link that asks for a language (?lang=en: a copy's link to the English
  // text that binds, tools/site_lang.py) is shown in it, this once.
  const asked = new URLSearchParams(location.search).get("lang");
  const wanted = (CODES.includes(asked) ? asked : null) || kept() || (page === "en" ? browser() : null);
  const copy = wanted && wanted !== page ? copyIn(wanted) : null;
  if (copy && copy !== location.pathname) location.replace(copy + location.search + location.hash);
  let words = null;
  // Its words: /<code>/words.js (tools/site_lang.py), deferred ahead of the
  // page's scripts; or the table a page made before it carries.
  const table = () => {
    try {
      words = words || globalThis.brickworksWords?.[page] || JSON.parse(document.getElementById("site-words")?.textContent || "null");
    } catch {}
    return words || {};
  };
  // [english] as this page says it, each {name} in it filled from [values].
  const say = (english, values = {}) => String(table()[english] ?? english)
    .replace(/\{(\w+)\}/g, (all, name) => (name in values ? String(values[name]) : all));
  // The app's language for a link into it: only one chosen or not English,
  // so the app's own choice stands for somebody who made none here.
  const carried = () => kept() || (page !== "en" ? page : browser() !== "en" ? browser() : null);
  const carry = () => {
    const code = carried();
    if (!code) return;
    for (const link of document.querySelectorAll('a[href^="/app"]')) {
      for (const name of ["href", "data-app"]) {
        if (!link.hasAttribute(name)) continue;
        const to = new URL(link.getAttribute(name), location.href);
        if (to.pathname !== "/app") continue;
        to.searchParams.set("lang", code);
        link.setAttribute(name, to.pathname + to.search + to.hash);
      }
    }
  };
  // A link into the studio with a page's own query (?view=<id>,
  // ?new=1&parts=<set>, ?copy=<id>) is served as the studio's one address,
  // nofollow, the whole one in data-app (api/_directory.js and web/card.js
  // studioAttrs): crawlers that take every href opened ~20,600 studios in
  // 6 hours from set and model pages, 8.5 MB each (crawlcut, 2026-12-20).
  // It is the whole one the moment a person points at it, focuses it or
  // presses it, so a click, a middle click, Copy link, a tap, Enter and a
  // screen reader all get it.
  const whole = (event) => {
    const link = event.target instanceof Element ? event.target.closest("a[data-app]") : null;
    if (!link) return;
    link.setAttribute("href", link.dataset.app);
    link.removeAttribute("data-app");
  };
  for (const type of ["pointerover", "pointerdown", "focusin", "keydown", "click", "contextmenu"]) {
    document.addEventListener(type, whole, true);
  }
  const choose = (code) => {
    if (!CODES.includes(code)) return;
    try {
      localStorage.setItem(KEY, code);
    } catch {}
    const copy = copyIn(code);
    // Without a language the address asked for, which would send it back.
    const query = new URLSearchParams(location.search);
    query.delete("lang");
    const search = query.toString() ? `?${query}` : "";
    if (code !== page && copy) location.assign(copy + search + location.hash);
    else carry();
  };
  window.brickworksLang = {
    code: page, chosen, choose, say,
    // A link into the app's language, as carry() gives it (web/card.js appAt).
    app: carried,
    locale: page === "en" ? "en-US" : page,
    number: (n) => Number(n).toLocaleString(page === "en" ? "en-US" : page),
  };
  document.addEventListener("DOMContentLoaded", () => {
    carry();
    // The choice kept; on a page with no copy, the language the app opens in.
    for (const choice of document.querySelectorAll("select[data-lang-choice]")) choice.value = kept() || page;
  });
  document.addEventListener("change", (event) => {
    const choice = event.target instanceof Element && event.target.closest("select[data-lang-choice]");
    if (choice) choose(choice.value);
  });
})();

// A kept sign-in marks <html data-signed="in"> before the first frame, so the
// home's feed drawn for them moves nothing (homefeed; who is account.js's).
(() => {
  try {
    const kept = JSON.parse(localStorage.getItem("brickworks.session") || "null");
    if (kept && kept.refresh_token) document.documentElement.dataset.signed = "in";
  } catch {
    // Nothing kept, or storage refused: signed out.
  }
})();

// The beta (betahome): its strip (betabar.js), its room (<html data-betabar>)
// decided before the first frame: as the page's <meta name="brickworks-beta"> says,
// unless what this browser heard is newer (checkdrift). Not on an embed or
// the consent page.
(() => {
  const root = document.documentElement;
  if (root.hasAttribute("data-embed") || /^\/(?:(?:de|fr|es)\/)?oauth\//.test(location.pathname)) return;
  let heard = null;
  try {
    heard = JSON.parse(localStorage.getItem("brickworks.beta") || "null");
  } catch {
    heard = null;
  }
  const page = document.querySelector('meta[name="brickworks-beta"]');
  const said = page && (!heard || Number(page.dataset.at || 0) >= Number(heard.at || 0)) ? page.content : "";
  const age = Date.now() - Number(heard?.at || 0);
  if (said === "open" || (!said && heard?.beta === "open" && age < 86400000)) root.dataset.beta = "open";
  if (said === "off" || (!said && heard?.beta === "off" && age < 600000)) {
    // Said for the page's own scripts (web/landing.js), which then ask nothing.
    window.brickworksBeta = "off";
    return;
  }
  // As web/betabar.js barShown reads it: "off", or a day's hiding not ended.
  let hidden = null;
  try {
    hidden = JSON.parse(localStorage.getItem("brickworks.betabar.hidden") || "null");
  } catch {
    hidden = null;
  }
  const shown = !(hidden === "off" || (typeof hidden === "number" && hidden > Date.now()));
  if (shown && (said === "open" || (!said && heard?.beta !== "off"))) root.dataset.betabar = "held";
  // Not loaded (offline), the room held for it goes.
  const load = () => import("/betabar.js").catch(() => { delete root.dataset.betabar; });
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", load);
  else load();
})();

// The site's notice (web/notice.js, console3), not on an embed or the consent page.
(() => {
  if (document.documentElement.hasAttribute("data-embed") || /^\/(?:(?:de|fr|es)\/)?oauth\//.test(location.pathname)) return;
  const load = () => import("/notice.js").catch(() => null);
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", load);
  else load();
})();

// Installing the site (web/push.js): the browser's install bar held from the
// first moment, offered from a second visit. Not on an embed or the consent page.
(() => {
  if (document.documentElement.hasAttribute("data-embed") || /^\/(?:(?:de|fr|es)\/)?oauth\//.test(location.pathname)) return;
  addEventListener("beforeinstallprompt", (event) => {
    event.preventDefault();
    window.brickworksInstall = event;
  });
  // Only once the page has loaded: a first visit waits on nothing of it.
  const load = () => import("/push.js").catch(() => null);
  if (document.readyState === "complete") load();
  else addEventListener("load", load, { once: true });
})();

// A no to counting (web/counting.js countingState's cheap half), read
// before anything is fetched for it (inreview L3, L2); [driven]: a check's
// browser that did not ask to be counted is a no too.
window.brickworksCountingNo = (driven = true) => {
  const kept = (key) => {
    try {
      return localStorage.getItem(key);
    } catch {
      return null;
    }
  };
  const dnt = String(navigator.doNotTrack ?? window.doNotTrack ?? navigator.msDoNotTrack ?? "");
  return dnt === "1" || dnt === "yes" || navigator.globalPrivacyControl === true || kept("brickworks.counting") === "no"
    || (driven && navigator.webdriver === true && kept("brickworks.counting.check") !== "1");
};

// The counter (web/tally.js, /counting) once the page is in and idle; never
// on an embed, the consent page or the console, nor after a no.
(() => {
  const root = document.documentElement;
  if (root.hasAttribute("data-embed") || /^\/(?:(?:de|fr|es)\/)?(?:oauth\/|admin)/.test(location.pathname)) return;
  if (window.brickworksCountingNo()) return;
  // The ask's room, held before the first frame where web/counting.js asks
  // (its asksFirst and laterHeld, repeated: change both; uxaudit12 #6).
  try {
    const L = localStorage, S = sessionStorage, now = Date.now(), gap = 18e5;
    const later = JSON.parse(L.getItem("brickworks.counting.later")) || {};
    if (L.getItem("brickworks.counting") !== "yes" && /^(?:Europe\/|(?:Etc\/.*|UTC|UCT|GMT.*|Universal|Zulu|Greenwich)?$|(?:Atlantic\/(?:Canary|Madeira|Azores|Reykjavik|Faroe|Jan_Mayen)|Arctic\/Longyearbyen|Africa\/Ceuta|America\/(?:Guadeloupe|Martinique|Cayenne|St_Barthelemy|Marigot)|Indian\/(?:Reunion|Mayotte)|Asia\/(?:Nicosia|Famagusta))$)/.test(Intl.DateTimeFormat().resolvedOptions().timeZone || "")
      && !(later.n >= 2 || S.getItem("brickworks.counting.later") || now - later.at < gap
        || (later.again && !S.getItem("brickworks.counting.again") && now - later.again >= gap))) {
      root.dataset.countask = "held";
      const asking = import("/counting-ask.js");
      const ask = () => asking.then((it) => it.ask()).catch(() => { delete root.dataset.countask; });
      if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", ask);
      else ask();
    }
  } catch {
    // Asked, if at all, once the counter loads.
  }
  const idle = (then) => (window.requestIdleCallback ? requestIdleCallback(then, { timeout: 4000 }) : setTimeout(then, 1500));
  const load = () => idle(() => import("/tally.js").catch(() => null));
  if (document.readyState === "complete") load();
  else addEventListener("load", load, { once: true });
})();

// How this visit came, for the owner's sign-up mail (api/_notify.js): the
// sending site and utm_ tags, this tab's, sent only with a sign-in code.
(() => {
  try {
    const KEY = "brickworks.came";
    // Each may throw (a browser that keeps nothing for the tab, a referrer
    // that is no address): then that is not known, and the rest still is.
    const safely = (act) => {
      try {
        return act(globalThis.sessionStorage);
      } catch {
        return null;
      }
    };
    let came = safely((store) => JSON.parse(store?.getItem(KEY) || "null"));
    if (!came || typeof came !== "object" || Array.isArray(came)) {
      came = {};
      const params = new URLSearchParams(location.search);
      for (const name of ["source", "medium", "campaign"]) {
        const value = String(params.get(`utm_${name}`) || "").trim();
        if (/^[A-Za-z0-9 ._+-]{1,60}$/.test(value)) came[name] = value;
      }
      const from = safely(() => (document.referrer ? new URL(document.referrer).hostname.toLowerCase() : "")) || "";
      if (from && from !== location.hostname && !/(^|\.)brickworks\.diy$/.test(from)) came.referrer = from.slice(0, 100);
      if (Object.keys(came).length) safely((store) => store?.setItem(KEY, JSON.stringify(came)));
    }
    if (Object.keys(came).length) globalThis.brickworksCame = Object.freeze(came);
  } catch {
    // Nothing known of how they came: the mail says so.
  }
})();

// A visit a post from the owner's social desk brought (utm_campaign=bw-<id>):
// told once with a nonce and nothing of the visitor, then taken out of the
// address; it keeps to /counting (inreview L2), a driven check's told too.
(() => {
  try {
    const params = new URLSearchParams(location.search);
    const campaign = params.get("utm_campaign") || "";
    if (!/^bw-[a-z0-9]{10}$/.test(campaign)) return;
    const nonce = Array.from(crypto.getRandomValues(new Uint8Array(16)), (byte) => (byte % 36).toString(36)).join("");
    const body = JSON.stringify({ campaign, nonce, path: location.pathname, source: params.get("utm_source") || "" });
    const tell = () => {
      const told = navigator.sendBeacon && navigator.sendBeacon("/api/plans?op=social_visit", new Blob([body], { type: "application/json" }));
      if (!told) {
        fetch("/api/plans?op=social_visit", { method: "POST", headers: { "content-type": "application/json" }, body, keepalive: true })
          .catch(() => null);
      }
    };
    let said = null;
    try {
      said = localStorage.getItem("brickworks.counting");
    } catch {
      said = null;
    }
    if (window.brickworksCountingNo(false)) {
      // Not told.
    } else if (said === "yes") tell();
    else {
      import("/counting.js").then((counting) => {
        if (counting.countingState() !== "ask") tell();
        else addEventListener("brickworks:counting", (event) => { if (event.detail?.on) tell(); }, { once: true });
      }).catch(() => null);
    }
    const untag = () => {
      const now = new URLSearchParams(location.search);
      for (const key of [...now.keys()]) if (key.startsWith("utm_")) now.delete(key);
      const rest = now.toString();
      history.replaceState(history.state, "", `${location.pathname}${rest ? `?${rest}` : ""}${location.hash}`);
    };
    if (document.readyState === "complete") untag();
    else addEventListener("load", untag, { once: true });
  } catch {
    // A browser without these counts nothing; the page is as it was.
  }
})();

// The header's mark turns (web/mark.js), asked for once the page is in.
addEventListener("load", () => {
  if (!document.querySelector(".site-head .mark") || matchMedia("(prefers-reduced-motion: reduce)").matches) return;
  const turns = document.createElement("script");
  turns.src = "/mark.js";
  document.head.append(turns);
}, { once: true });
