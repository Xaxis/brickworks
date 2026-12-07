#!/usr/bin/env python3
"""The pointer the X server is drawing now, as pixels: what a person sees.

    python3 tools/x_cursor.py OUT.json [--pictures=DIR] [--shot=SHOT.png --window=X,Y --crop=OUT.png]

A probe can read the shape it asked for (DisplayServer.cursor_get_shape) and
the app's own word for its state, but neither says which picture the screen
shows: a shape whose image the app replaced reads back as the same shape. The
X server knows (XFixesGetCursorImage), so this asks it, on $DISPLAY (an Xvfb's,
in a probe run).

OUT.json gets where the pointer is, its size and hotspot, the name the image
was loaded under if it has one ("left_ptr", "hand2"), and with --pictures, the
nearest of the PNGs in DIR (the app's cursor pictures, drawn by the probe at
the scale it shows them) and how near: the mean difference per pixel, 0 to 1.
A platform cursor is far from all of them.

With --shot, the pointer is drawn onto that picture of the window (at the
window's place on the screen, --window) and the area round it saved to --crop,
since no screenshot of a window carries the pointer.
"""
import ctypes
import json
import os
import sys

from PIL import Image


class XFixesCursorImage(ctypes.Structure):
    _fields_ = [
        ("x", ctypes.c_short), ("y", ctypes.c_short),
        ("width", ctypes.c_ushort), ("height", ctypes.c_ushort),
        ("xhot", ctypes.c_ushort), ("yhot", ctypes.c_ushort),
        ("cursor_serial", ctypes.c_ulong),
        ("pixels", ctypes.POINTER(ctypes.c_ulong)),
        ("atom", ctypes.c_ulong),
        ("name", ctypes.c_char_p),
    ]


def grab() -> tuple[dict, Image.Image]:
    x11 = ctypes.cdll.LoadLibrary("libX11.so.6")
    fixes = ctypes.cdll.LoadLibrary("libXfixes.so.3")
    x11.XOpenDisplay.restype = ctypes.c_void_p
    x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
    x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
    x11.XFree.argtypes = [ctypes.c_void_p]
    fixes.XFixesGetCursorImage.restype = ctypes.POINTER(XFixesCursorImage)
    fixes.XFixesGetCursorImage.argtypes = [ctypes.c_void_p]
    display = x11.XOpenDisplay(None)
    if not display:
        raise SystemExit(f"x_cursor: no X display at DISPLAY={os.environ.get('DISPLAY', '')!r}")
    shown = fixes.XFixesGetCursorImage(display)
    if not shown:
        x11.XCloseDisplay(display)
        raise SystemExit("x_cursor: the server gave no cursor image (no XFixes?)")
    c = shown.contents
    w, h = c.width, c.height
    # Each pixel an unsigned long holding premultiplied ARGB in its low 32 bits.
    data = bytearray(w * h * 4)
    for i in range(w * h):
        p = c.pixels[i] & 0xFFFFFFFF
        a = (p >> 24) & 0xFF
        r, g, b = (p >> 16) & 0xFF, (p >> 8) & 0xFF, p & 0xFF
        if 0 < a < 255:
            r, g, b = (min(255, v * 255 // a) for v in (r, g, b))
        data[i * 4:i * 4 + 4] = bytes((r, g, b, a))
    info = {"x": c.x, "y": c.y, "width": w, "height": h, "xhot": c.xhot, "yhot": c.yhot,
            "name": (c.name or b"").decode("utf-8", "replace")}
    x11.XFree(shown)
    x11.XCloseDisplay(display)
    return info, Image.frombytes("RGBA", (w, h), bytes(data))


def distance(a: Image.Image, b: Image.Image) -> float:
    """Mean difference per pixel, colour weighted by coverage, 0 to 1."""
    size = (max(a.width, b.width), max(a.height, b.height))
    pa, pb = Image.new("RGBA", size), Image.new("RGBA", size)
    pa.paste(a, (0, 0))
    pb.paste(b, (0, 0))
    total = 0.0
    for (r1, g1, b1, a1), (r2, g2, b2, a2) in zip(pa.getdata(), pb.getdata()):
        x, y = a1 / 255.0, a2 / 255.0
        total += abs(x - y) + (abs(r1 * x - r2 * y) + abs(g1 * x - g2 * y) + abs(b1 * x - b2 * y)) / 765.0
    return total / (size[0] * size[1])


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    out = sys.argv[1]
    opts = dict(a[2:].split("=", 1) for a in sys.argv[2:] if a.startswith("--") and "=" in a)
    info, cursor = grab()
    pictures = opts.get("pictures", "")
    if pictures and os.path.isdir(pictures):
        best, score = "", 1e9
        for name in sorted(os.listdir(pictures)):
            if not name.endswith(".png"):
                continue
            d = distance(cursor, Image.open(os.path.join(pictures, name)).convert("RGBA"))
            if d < score:
                best, score = name[:-4], d
        info["nearest"], info["score"] = best, round(score, 4)
    shot, crop = opts.get("shot", ""), opts.get("crop", "")
    if shot and crop and os.path.exists(shot):
        wx, wy = (int(v) for v in opts.get("window", "0,0").split(","))
        picture = Image.open(shot).convert("RGBA")
        at = (info["x"] - wx - info["xhot"], info["y"] - wy - info["yhot"])
        picture.alpha_composite(cursor, (max(0, at[0]), max(0, at[1])))
        px, py = info["x"] - wx, info["y"] - wy
        box = (max(0, px - 160), max(0, py - 110), min(picture.width, px + 160), min(picture.height, py + 110))
        cut = picture.crop(box)
        # Twice the size, pixel for pixel, so the pointer can be told apart.
        cut.resize((cut.width * 2, cut.height * 2), Image.NEAREST).save(crop)
        info["crop"] = crop
    with open(out, "w") as f:
        json.dump(info, f)
    return 0


if __name__ == "__main__":
    sys.exit(main())
