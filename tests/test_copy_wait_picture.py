"""Make your own version's wait asks only for a picture that is there
(picguess, 2026-12-30).

The studio's wait for a copy (src/boot/shell.html, ?copy=<id>) showed the
link's picture by asking /m/<id>.webp, then /m/<id>.png when that failed: a
model shared from the site has no .webp, so every such copy began with a 404
(Vercel requests the owner pays for), and one with no picture at all with
two. Now it asks the one the link's answer (api/share.js ?id=, already
prefetched for the app) says it has: has_thumb its card's .webp, has_image its
page's .png, else none, the picture's place folded away. The wait's own code
runs here, in node, on a page of stand-ins.
"""

from __future__ import annotations

import json
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

RUN = r"""
import { readFileSync } from "node:fs";
import vm from "node:vm";
const shell = readFileSync("src/boot/shell.html", "utf8");
const from = shell.indexOf("// Make your own version's wait named");
const code = shell.slice(from, shell.indexOf("\n})();\n", from) + 6);
const wait = (answer) => {
  const asked = [];
  const made = [];
  const classes = () => { const on = new Set(); return { add: (n) => on.add(n), has: (n) => on.has(n), on }; };
  const element = (tag) => {
    const one = { tag, classList: classes(), attributes: {}, setAttribute(n, v) { this.attributes[n] = v; },
      getAttribute(n) { return n === "src" ? this._src ?? null : this.attributes[n] ?? null; },
      replaceChildren() {}, insertBefore(child) { made.push(child); } };
    Object.defineProperty(one, "src", { get() { return this._src; }, set(v) { this._src = v; asked.push(v); } });
    return one;
  };
  const box = element("div");
  const line = element("p");
  const store = () => { const kept = {}; return { getItem: (k) => kept[k] ?? null, setItem: (k, v) => { kept[k] = v; },
    removeItem: (k) => { delete kept[k]; } }; };
  const page = { location: { search: "?copy=Pr0bePicP1" }, URLSearchParams, JSON, String, Array,
    document: { getElementById: (id) => (id === "tip" ? box : id === "tip-text" ? line : null),
      createElement: element },
    localStorage: store(), sessionStorage: store(), bootTips: { stop() {} },
    loaderSays: (words, said) => words.replace("{name}", said.name), setTimeout: (f) => f(),
    brickworksSharePrefetch: answer === undefined ? undefined
      : { id: "Pr0bePicP1", done: true, status: 200, text: JSON.stringify(answer) } };
  page.window = page;
  vm.runInNewContext(code, page);
  const picture = made.find((one) => one.tag === "img");
  return { asked, folded: Boolean(picture?.classList.has("none")), words: page.brickworksCopying?.words ?? null };
};
console.log(JSON.stringify({
  both: wait({ name: "Both", has_thumb: true, has_image: true }),
  page: wait({ name: "Page alone", has_thumb: false, has_image: true }),
  none: wait({ name: "No picture", has_thumb: false, has_image: false }),
  older: wait({ name: "An older answer" }),
  unasked: wait(undefined),
}));
"""


def test_the_copy_wait_asks_only_the_picture_its_link_has() -> None:
    if shutil.which("node") is None:
        return
    done = subprocess.run(["node", "--input-type=module", "-e", RUN], cwd=ROOT, capture_output=True, text=True,
                          timeout=60, stdin=subprocess.DEVNULL)
    assert done.returncode == 0, done.stdout + done.stderr
    said = json.loads(done.stdout.strip().splitlines()[-1])
    assert said["both"]["asked"] == ["/m/Pr0bePicP1.webp"] and not said["both"]["folded"], said["both"]
    assert said["page"]["asked"] == ["/m/Pr0bePicP1.png"] and not said["page"]["folded"], said["page"]
    # None there, or none said (an answer from before has_thumb): nothing
    # asked, the picture's place folded away; the wait still names the copy.
    for case in ("none", "older", "unasked"):
        assert said[case]["asked"] == [] and said[case]["folded"], (case, said[case])
    assert "No picture" in said["none"]["words"], said["none"]
