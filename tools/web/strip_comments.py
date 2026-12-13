#!/usr/bin/env python3
"""The site's stylesheets and scripts as served: their comments left in the checkout (speed6, 2026-12-13).

    python3 tools/web/strip_comments.py FILE...      each file's bytes and what stripping saves, nothing written
    python3 tools/web/strip_comments.py --check DIR  every script and stylesheet tools/site.py would strip in DIR,
                                                     stripped, said the same program by esbuild (when the viewer's
                                                     cached deps have it): what was proved once by hand, again

This code says why it is the way it is in its comments, and they are half of what a first visit to the home
fetches: site.css 60 KB of brotli, 33 of it comments; the home's scripts 139 KB, 58 of it comments (zlib -9).
On a phone's slow 3G the home's stylesheet, which every page waits for before it draws anything, finished
3.9 s after the page because it shared the line with the scripts the page asks for at the same moment
(speed6's home pairs). tools/site.py writes the site with them taken out of every stylesheet, every
<style> of a page and every script of web/; the checkout keeps them.

What is taken out, and nothing else:
- CSS: every /* */ comment, outside strings. One between two tokens leaves a space.
- JavaScript: every // and /* */ comment outside strings, template literals (and the code in their ${}) and
  regular expression literals; a block comment holding a line break leaves the break (a return before it
  ends the statement either way), any other a space where one is needed. A line left blank by a comment that
  was all of it goes with it. /*! ... */ (a licence) and //# (a source map) stay.
A regular expression is told from a division as the language does by what comes before the slash: after a
name, a number, a string, ) or ] it divides; after a keyword that takes an expression (return, typeof, ...),
an operator or a bracket opening, it begins a pattern. Code that defeats this (a pattern right after a block's
closing brace on the same line) is not in web/: --check proves every file the same program after.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

# After these words a slash begins a regular expression, not a division.
_EXPRESSION_WORDS = {"return", "typeof", "instanceof", "in", "of", "new", "delete", "void", "throw", "case", "do",
                     "else", "yield", "await", "export", "default", "extends"}
_NAME = re.compile(r"[A-Za-z0-9_$\u0080-￿]")


def strip_css(text: str) -> str:
    """[text], a stylesheet, without its comments."""
    out: list[str] = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c in "\"'":
            j = i + 1
            while j < n and text[j] != c:
                j += 2 if text[j] == "\\" else 1
            out.append(text[i:j + 1])
            i = j + 1
        elif text.startswith("/*", i) and not text.startswith("/*!", i):
            end = text.find("*/", i + 2)
            end = n if end < 0 else end + 2
            _gap(out, text, end, spaced=False)
            i = end
        else:
            out.append(c)
            i += 1
    return _drop_blank_left("".join(out))


def strip_js(text: str) -> str:
    """[text], a script or a module, without its comments."""
    out: list[str] = []
    i, n = 0, len(text)
    # Each ${ of an open template literal: the depth of braces it was opened at.
    templates: list[int] = []
    depth = 0
    last = ""  # the last token: "name", "word:<keyword>", "num", "str", or the punctuator itself
    while i < n:
        c = text[i]
        if c == "/" and text.startswith("//", i):
            if text.startswith("//#", i) or text.startswith("//@", i):
                end = text.find("\n", i)
                end = n if end < 0 else end
                out.append(text[i:end])
                i = end
                continue
            end = text.find("\n", i)
            end = n if end < 0 else end
            _gap(out, text, end)
            i = end
        elif c == "/" and text.startswith("/*", i):
            end = text.find("*/", i + 2)
            end = n if end < 0 else end + 2
            if text.startswith("/*!", i):
                out.append(text[i:end])
            else:
                _gap(out, text, end, breaks="\n" in text[i:end])
            i = end
        elif c == "/":
            if last in ("name", "num", "str", ")", "]"):
                out.append(c)
                last = "/"
                i += 1
            else:
                j = i + 1
                in_class = False
                while j < n:
                    d = text[j]
                    if d == "\\":
                        j += 2
                        continue
                    if d == "\n":
                        raise ValueError(f"strip_comments: a regular expression runs past its line at {i}")
                    if d == "[":
                        in_class = True
                    elif d == "]":
                        in_class = False
                    elif d == "/" and not in_class:
                        break
                    j += 1
                j += 1
                while j < n and _NAME.match(text[j]):
                    j += 1
                out.append(text[i:j])
                last = "str"
                i = j
        elif c in "\"'":
            j = i + 1
            while j < n and text[j] != c:
                if text[j] == "\n":
                    raise ValueError(f"strip_comments: a string runs past its line at {i}")
                j += 2 if text[j] == "\\" else 1
            out.append(text[i:j + 1])
            last = "str"
            i = j + 1
        elif c == "`" or (c == "}" and templates and templates[-1] == depth):
            # A template literal's text, from its start or from the } that closes one of its ${}.
            if c == "}":
                templates.pop()
            j = i + 1
            while j < n:
                if text[j] == "\\":
                    j += 2
                    continue
                if text[j] == "`":
                    break
                if text.startswith("${", j):
                    break
                j += 1
            if j < n and text[j] == "`":
                out.append(text[i:j + 1])
                last = "str"
                i = j + 1
            else:
                out.append(text[i:j + 2])
                templates.append(depth)
                last = "("
                i = j + 2
        elif _NAME.match(c):
            j = i
            while j < n and _NAME.match(text[j]):
                j += 1
            word = text[i:j]
            out.append(word)
            last = "num" if word[0].isdigit() else (f"word:{word}" if word in _EXPRESSION_WORDS else "name")
            if word[0].isdigit() and j < n and text[j] == "." :
                # 1.5: the fraction is part of the number.
                k = j + 1
                while k < n and _NAME.match(text[k]):
                    k += 1
                out.append(text[j:k])
                j = k
            i = j
        else:
            if c == "{":
                depth += 1
            elif c == "}":
                depth -= 1
            out.append(c)
            if not c.isspace():
                last = c
            i += 1
    return _drop_blank_left("".join(out))


def strip_page_styles(page: str) -> str:
    """[page], HTML, with the comments of its <style> blocks taken out; the rest as it is."""
    return re.sub(r"(<style\b[^>]*>)(.*?)(</style>)", lambda m: m.group(1) + strip_css(m.group(2)) + m.group(3),
                  page, flags=re.S | re.I)


# An inline script that is code: no src, and no type or a script's (not JSON, not a template).
_CODE_SCRIPT = re.compile(r"(<script\b(?![^>]*\bsrc=)(?:(?![^>]*\btype=)|[^>]*\btype=[\"']?(?:module|text/javascript)\b)[^>]*>)(.*?)(</script>)",
                          re.S | re.I)


def strip_page(page: str) -> str:
    """[page], HTML, with the comments of its <style> blocks and its inline scripts taken out (the studio's page,
    src/boot/shell.html as the export fills it); the rest as it is."""
    page = strip_page_styles(page)
    return _CODE_SCRIPT.sub(lambda m: m.group(1) + strip_js(m.group(2)) + m.group(3), page)


# A line a comment was all of is marked so and dropped with its break; a blank line written as such stays.
_LEFT = "\0"


def _gap(out: list[str], text: str, end: int, breaks: bool = False, spaced: bool = True) -> None:
    """What a comment ending at [end] leaves: the mark of a line it was all of (its own break stays, after
    it); else a break where it held one; else a space between two tokens that would otherwise touch
    ([spaced]: a script's; in a stylesheet a comment between two tokens is nothing); else nothing."""
    before = "".join(out[-1:])
    at_line_start = True
    for piece in reversed(out):
        if piece and not piece.strip(" \t"):
            continue
        at_line_start = piece.endswith("\n")
        break
    after = text[end:end + 1]
    if at_line_start and after in ("\n", "\r", ""):
        out.append(_LEFT)
    elif breaks:
        out.append("\n")
    elif spaced and before and not before[-1].isspace() and after and not after.isspace():
        out.append(" ")


def _drop_blank_left(text: str) -> str:
    """The lines marked as left by a comment, gone with their break; trailing spaces a comment left, gone."""
    lines = text.split("\n")
    kept = [line for line in lines if not (_LEFT in line and not line.replace(_LEFT, "").strip())]
    return "\n".join(line.replace(_LEFT, "").rstrip(" \t") if _LEFT in line else line for line in kept)


# web/'s files that are not ours to strip: a vendored build, and the counter's script as its makers ship it.
LEFT_AS_THEY_ARE = ("model-viewer-", "ov/")


def strippable(rel: str) -> bool:
    """Whether tools/site.py strips the file at [rel] (a path under web/)."""
    return rel.endswith((".css", ".js")) and not rel.startswith(LEFT_AS_THEY_ARE)


def strip_file(rel: str, text: str) -> str:
    if rel.endswith(".css"):
        return strip_css(text)
    if rel.endswith(".js"):
        return strip_js(text)
    if rel.endswith(".html"):
        return strip_page_styles(text)
    return text


def _check(folder: Path) -> int:
    """Each stripped file the same program as its source, by esbuild's whitespace-minified printing of both."""
    import json
    import subprocess
    esbuild = Path.home() / ".cache/brickworks/viewerdeps/node_modules/esbuild/bin/esbuild"
    if not esbuild.exists():
        print(f"strip_comments: no esbuild at {esbuild} (node tools/viewer/build.mjs --deps=... caches it)")
        return 2
    def printed(code: str, loader: str) -> str:
        done = subprocess.run([str(esbuild), f"--loader={loader}", "--minify-whitespace", "--log-level=error",
                               "--legal-comments=none", "--charset=utf8"],
                              input=code, capture_output=True, text=True, check=False)
        return done.stdout if done.returncode == 0 else f"ERROR {done.stderr}"

    # The check itself: a stripped program that is not the same is caught.
    if printed("a = 1 / 2; // x\nb = /re/g;", "js") == printed("a = 1 / 2;\nb = /rf/g;", "js"):
        print("strip_comments --check: esbuild told two programs apart as one")
        return 1
    bad = 0
    files = [p for p in sorted(folder.rglob("*")) if p.is_file()
             and (strippable(p.relative_to(folder).as_posix()) or p.suffix == ".html")]
    for path in files:
        rel = path.relative_to(folder).as_posix()
        src = path.read_bytes().decode("utf-8")
        if rel.endswith(".html"):
            # Each <style> of a page, as a stylesheet.
            pairs = list(zip(re.findall(r"<style\b[^>]*>(.*?)</style>", src, flags=re.S | re.I),
                             re.findall(r"<style\b[^>]*>(.*?)</style>", strip_page_styles(src), flags=re.S | re.I)))
            if len(pairs) != len(re.findall(r"<style\b", src, flags=re.I)) or re.sub(
                    r"<style\b[^>]*>.*?</style>", "", src, flags=re.S | re.I) != re.sub(
                    r"<style\b[^>]*>.*?</style>", "", strip_page_styles(src), flags=re.S | re.I):
                bad += 1
                print(f"  DIFFERS  {rel}: outside its <style>s")
            for a_css, b_css in pairs:
                if printed(a_css, "css") != printed(b_css, "css"):
                    bad += 1
                    print(f"  DIFFERS  {rel}: a <style>")
            continue
        loader = "css" if rel.endswith(".css") else "js"
        a, b = printed(src, loader), printed(strip_file(rel, src), loader)
        if a != b or a.startswith("ERROR"):
            bad += 1
            print(f"  DIFFERS  {rel}: {json.dumps((a[:120], b[:120]))}")
    print(f"strip_comments --check: {len(files) - bad} of {len(files)} the same program stripped"
          " (scripts and stylesheets whole, pages by their <style>s)")
    return 1 if bad else 0


def _check_page(path: Path) -> int:
    """The studio's page stripped (strip_page) the same page: each <style> and inline script the same program by
    esbuild, everything outside them byte for byte."""
    import subprocess
    esbuild = Path.home() / ".cache/brickworks/viewerdeps/node_modules/esbuild/bin/esbuild"
    if not esbuild.exists():
        print(f"strip_comments: no esbuild at {esbuild}")
        return 2
    src = path.read_bytes().decode("utf-8")
    made = strip_page(src)
    blocks = r"<(style|script)\b[^>]*>(.*?)</\1>"
    outside = lambda page: re.sub(blocks, "", page, flags=re.S | re.I)  # noqa: E731

    def printed(code: str, loader: str) -> str:
        done = subprocess.run([str(esbuild), f"--loader={loader}", "--minify-whitespace", "--log-level=error",
                               "--legal-comments=none", "--charset=utf8"],
                              input=code, capture_output=True, text=True, check=False)
        return done.stdout if done.returncode == 0 else f"ERROR {done.stderr}"
    bad = int(outside(src) != outside(made))
    pairs = list(zip(re.findall(blocks, src, flags=re.S | re.I), re.findall(blocks, made, flags=re.S | re.I)))
    for (kind, a), (_, b) in pairs:
        if kind.lower() == "script" and not a.strip():
            continue
        loader = "css" if kind.lower() == "style" else "js"
        if a != b and printed(a, loader) != printed(b, loader):
            bad += 1
            print(f"  DIFFERS  a <{kind}> of {path}")
    print(f"strip_comments --check-page {path}: {len(src)} -> {len(made)} chars, {len(pairs)} blocks, "
          + ("the same page" if not bad else f"{bad} DIFFER"))
    return 1 if bad else 0


if __name__ == "__main__":
    if sys.argv[1:2] == ["--check"]:
        sys.exit(_check(Path(sys.argv[2])))
    if sys.argv[1:2] == ["--check-page"]:
        sys.exit(_check_page(Path(sys.argv[2])))
    if sys.argv[1:2] == ["--page"]:
        # In place: the export's index.html, before it is compressed (tools/export.sh).
        page = Path(sys.argv[2])
        source = page.read_bytes().decode("utf-8")
        made = strip_page(source)
        page.write_bytes(made.encode("utf-8"))
        print(f"strip_comments: {page} {len(source)} -> {len(made)} chars, its comments left in src/boot/shell.html")
        sys.exit(0)
    import zlib
    for name in sys.argv[1:]:
        source = Path(name).read_text(encoding="utf-8")
        made = strip_file(name, source)
        print(f"{name}: {len(source)} -> {len(made)} bytes, zlib {len(zlib.compress(source.encode(), 9))}"
              f" -> {len(zlib.compress(made.encode(), 9))}")
