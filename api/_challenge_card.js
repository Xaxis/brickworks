// A challenge's own card where its link is shared (seorender, 2026-12-27):
// a month with no entries yet, and a week before its first, showed the
// site's picture (share.png) in every chat app and result, the same as any
// page. Now each month's and week's page names /challenge/N.png (and
// /de/challenge/N.png in its copies) as its og:image: its title on the
// site's look, what it is and its days, beside the picture of its model
// where it has one (its cover, a winner, an entry, the week's stack or its
// template, as pictureFor and promptPicture chose for its link before), the
// site's mark at its head. The hub's /challenge.png sends to the card of the
// challenge it shows.
//
// Drawn in plain JavaScript, as the site's other pictures are
// (api/_flatlay.js): a function has no graphics card. The words are drawn
// from Liberation Sans (assets/fonts, SIL OFL) by a TrueType reader and a
// rasterizer below, each glyph's outline filled with the non-zero rule at
// five rows a pixel; the model's picture is read from its PNG and laid on
// the renders' own ground. The address carries what is drawn (?v=, cardVersion),
// so the CDN keeps each a year and a change of title or picture is a new
// address: nothing is drawn per view.
import { existsSync, readFileSync } from "node:fs";
import { inflateSync } from "node:zlib";

export const CARD_WIDTH = 1200;
export const CARD_HEIGHT = 630;

// The site's light look (web/site.css :root[data-theme="light"]) and the
// renders' ground (api/_flatlay.js).
const BG = [251, 251, 250];
const INK = [17, 19, 23];
const INK_SOFT = [69, 74, 84];
const ACCENT = [242, 205, 55];
const ACCENT_INK = [122, 91, 0];
const GROUND_TOP = [237, 239, 244];
const GROUND_FOOT = [204, 211, 221];

// ---------------------------------------------------------------------------
// TrueType: the tables a line of text needs (cmap, glyf, loca, hmtx, kern).

const fonts = new Map();

/// The font [name] ("Bold", "Regular"), read once: beside the function in a
/// deployment (tools/package_api.sh), else from assets/fonts.
export function fontNamed(name) {
  if (fonts.has(name)) return fonts.get(name);
  let font = null;
  for (const where of [`./_font_${name.toLowerCase()}.ttf`, `../assets/fonts/LiberationSans-${name}.ttf`]) {
    const url = new URL(where, import.meta.url);
    if (existsSync(url)) {
      font = fontOf(readFileSync(url));
      break;
    }
  }
  fonts.set(name, font);
  return font;
}

/// [bytes] (a .ttf) read: {unitsPerEm, ascender, descender, glyph(code),
/// advance(glyph), kern(left, right), outline(glyph)}.
export function fontOf(bytes) {
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  const u16 = (at) => view.getUint16(at);
  const i16 = (at) => view.getInt16(at);
  const u32 = (at) => view.getUint32(at);
  const tables = {};
  for (let i = 0; i < u16(4); i += 1) {
    const at = 12 + i * 16;
    tables[String.fromCharCode(...bytes.subarray(at, at + 4))] = u32(at + 8);
  }
  const unitsPerEm = u16(tables.head + 18);
  const longLoca = i16(tables.head + 50) === 1;
  const ascender = i16(tables.hhea + 4);
  const descender = i16(tables.hhea + 6);
  const metrics = u16(tables.hhea + 34);
  // The character map: Unicode's full (format 12) where there is one, else its BMP (format 4).
  let full = 0;
  let bmp = 0;
  for (let i = 0; i < u16(tables.cmap + 2); i += 1) {
    const [platform, encoding, offset] = [u16(tables.cmap + 4 + i * 8), u16(tables.cmap + 6 + i * 8), u32(tables.cmap + 8 + i * 8)];
    const format = u16(tables.cmap + offset);
    if (platform === 3 && encoding === 10 && format === 12) full = tables.cmap + offset;
    if (platform === 3 && (encoding === 1 || encoding === 0) && format === 4) bmp = tables.cmap + offset;
  }
  const glyph = (code) => {
    if (full) {
      for (let g = 0, n = u32(full + 12); g < n; g += 1) {
        const at = full + 16 + g * 12;
        if (code >= u32(at) && code <= u32(at + 4)) return u32(at + 8) + code - u32(at);
      }
      return 0;
    }
    if (!bmp || code > 0xffff) return 0;
    const segments = u16(bmp + 6) / 2;
    const ends = bmp + 14;
    const starts = ends + segments * 2 + 2;
    const deltas = starts + segments * 2;
    const ranges = deltas + segments * 2;
    for (let s = 0; s < segments; s += 1) {
      if (code > u16(ends + s * 2)) continue;
      const start = u16(starts + s * 2);
      if (code < start) return 0;
      const range = u16(ranges + s * 2);
      if (!range) return (code + i16(deltas + s * 2)) & 0xffff;
      const g = u16(ranges + s * 2 + range + (code - start) * 2);
      return g ? (g + i16(deltas + s * 2)) & 0xffff : 0;
    }
    return 0;
  };
  const advance = (g) => u16(tables.hmtx + 4 * Math.min(g, metrics - 1));
  // Kerning pairs (kern format 0), by left << 16 | right.
  const pairs = new Map();
  if (tables.kern) {
    let at = tables.kern + 4;
    for (let t = 0; t < u16(tables.kern + 2); t += 1) {
      const length = u16(at + 2);
      const coverage = u16(at + 4);
      if ((coverage >> 8) === 0 && (coverage & 1)) {
        for (let p = 0, n = u16(at + 6); p < n; p += 1) {
          const one = at + 14 + p * 6;
          pairs.set(u16(one) * 65536 + u16(one + 2), i16(one + 4));
        }
      }
      at += length;
    }
  }
  const kern = (left, right) => pairs.get(left * 65536 + right) || 0;
  const loca = (g) => (longLoca ? u32(tables.loca + g * 4) : u16(tables.loca + g * 2) * 2);
  /// Glyph [g]'s contours, each a list of {x, y, on} in font units.
  const outline = (g, depth = 0) => {
    const start = loca(g);
    if (start === loca(g + 1) || depth > 4) return [];
    const at = tables.glyf + start;
    const contours = i16(at);
    if (contours < 0) {
      // Made of others (an accented letter: its letter and its accent).
      const out = [];
      let p = at + 10;
      for (let more = true; more;) {
        const flags = u16(p);
        const part = u16(p + 2);
        p += 4;
        let [dx, dy] = [0, 0];
        if (flags & 1) {
          [dx, dy] = [i16(p), i16(p + 2)];
          p += 4;
        } else {
          [dx, dy] = [view.getInt8(p), view.getInt8(p + 1)];
          p += 2;
        }
        let [a, b, c, d] = [1, 0, 0, 1];
        const f2 = (q) => i16(q) / 16384;
        if (flags & 8) {
          a = d = f2(p);
          p += 2;
        } else if (flags & 0x40) {
          [a, d] = [f2(p), f2(p + 2)];
          p += 4;
        } else if (flags & 0x80) {
          [a, b, c, d] = [f2(p), f2(p + 2), f2(p + 4), f2(p + 6)];
          p += 8;
        }
        if (!(flags & 2)) [dx, dy] = [0, 0];
        for (const contour of outline(part, depth + 1)) {
          out.push(contour.map((pt) => ({ x: a * pt.x + c * pt.y + dx, y: b * pt.x + d * pt.y + dy, on: pt.on })));
        }
        more = Boolean(flags & 0x20);
      }
      return out;
    }
    const ends = Array.from({ length: contours }, (_, i) => u16(at + 10 + i * 2));
    const count = contours ? ends[contours - 1] + 1 : 0;
    let p = at + 10 + contours * 2;
    p += 2 + u16(p);
    const flags = [];
    while (flags.length < count) {
      const flag = bytes[p++];
      flags.push(flag);
      if (flag & 8) for (let r = bytes[p++]; r > 0; r -= 1) flags.push(flag);
    }
    const coords = (short, same) => {
      const out = [];
      let value = 0;
      for (const flag of flags.slice(0, count)) {
        if (flag & short) value += (flag & same ? 1 : -1) * bytes[p++];
        else if (!(flag & same)) {
          value += i16(p);
          p += 2;
        }
        out.push(value);
      }
      return out;
    };
    const xs = coords(2, 16);
    const ys = coords(4, 32);
    const out = [];
    let first = 0;
    for (const end of ends) {
      out.push(xs.slice(first, end + 1).map((x, k) => ({ x, y: ys[first + k], on: Boolean(flags[first + k] & 1) })));
      first = end + 1;
    }
    return out;
  };
  return { unitsPerEm, ascender, descender, glyph, advance, kern, outline };
}

// ---------------------------------------------------------------------------
// Words as edges, and edges as coverage.

/// [char]'s glyph in [font]: a space the font has no glyph for (a narrow
/// no-break space before a French "?") a space, any other it lacks none (0,
/// drawn as nothing rather than the font's box).
function glyphOf(font, char) {
  const g = font.glyph(char.codePointAt(0));
  return g || (/\s/.test(char) ? font.glyph(32) : 0);
}

/// The width of [text] in [font] at [size] pixels.
export function measure(font, text, size) {
  const scale = size / font.unitsPerEm;
  let width = 0;
  let last = -1;
  for (const char of String(text)) {
    const g = glyphOf(font, char);
    if (last >= 0) width += font.kern(last, g) * scale;
    width += font.advance(g) * scale;
    last = g;
  }
  return width;
}

/// The edges of [text] in [font] at [size] pixels, its baseline at [y] and
/// its start at [x]: [[x0, y0, x1, y1], ...], each curve in short lines.
function edgesOf(font, text, size, x, y) {
  const scale = size / font.unitsPerEm;
  const edges = [];
  let pen = x;
  let last = -1;
  for (const char of String(text)) {
    const g = glyphOf(font, char);
    if (last >= 0) pen += font.kern(last, g) * scale;
    for (const contour of g ? font.outline(g) : []) {
      if (contour.length < 2) continue;
      const at = (pt) => [pen + pt.x * scale, y - pt.y * scale];
      // Off-curve points two in a row have an on-curve one between them.
      const points = [];
      contour.forEach((pt, k) => {
        const next = contour[(k + 1) % contour.length];
        points.push(pt);
        if (!pt.on && !next.on) points.push({ x: (pt.x + next.x) / 2, y: (pt.y + next.y) / 2, on: true });
      });
      const begin = points.findIndex((pt) => pt.on);
      if (begin < 0) continue;
      const ring = [...points.slice(begin), ...points.slice(0, begin)];
      let from = at(ring[0]);
      for (let k = 1; k <= ring.length; k += 1) {
        const pt = ring[k % ring.length];
        if (pt.on) {
          const to = at(pt);
          edges.push([...from, ...to]);
          from = to;
        } else {
          const control = at(pt);
          const to = at(ring[(k + 1) % ring.length]);
          const steps = Math.max(2, Math.min(16, Math.ceil(Math.hypot(to[0] - from[0], to[1] - from[1]) / 3)));
          let before = from;
          for (let s = 1; s <= steps; s += 1) {
            const t = s / steps;
            const point = [(1 - t) ** 2 * from[0] + 2 * (1 - t) * t * control[0] + t * t * to[0],
              (1 - t) ** 2 * from[1] + 2 * (1 - t) * t * control[1] + t * t * to[1]];
            edges.push([...before, ...point]);
            before = point;
          }
          from = to;
          k += 1;
        }
      }
    }
    pen += font.advance(g) * scale;
    last = g;
  }
  return edges;
}

const ROWS = 5;

/// [edges] filled into [picture] ({width, height, data} RGBA) in [colour]:
/// the non-zero rule, five rows a pixel, each row's spans to the fraction of
/// a pixel.
function fill(picture, edges, colour) {
  const { width, height, data } = picture;
  if (!edges.length) return;
  const top = Math.max(0, Math.floor(Math.min(...edges.map((e) => Math.min(e[1], e[3])))));
  const foot = Math.min(height, Math.ceil(Math.max(...edges.map((e) => Math.max(e[1], e[3])))));
  const cover = new Float32Array(width);
  for (let py = top; py < foot; py += 1) {
    cover.fill(0);
    let any = false;
    for (let r = 0; r < ROWS; r += 1) {
      const y = py + (r + 0.5) / ROWS;
      const crossings = [];
      for (const [x0, y0, x1, y1] of edges) {
        if ((y0 <= y && y1 > y) || (y1 <= y && y0 > y)) crossings.push([x0 + ((y - y0) * (x1 - x0)) / (y1 - y0), y1 > y0 ? 1 : -1]);
      }
      if (!crossings.length) continue;
      crossings.sort((a, b) => a[0] - b[0]);
      let winding = 0;
      for (let k = 0; k < crossings.length - 1; k += 1) {
        winding += crossings[k][1];
        if (!winding) continue;
        const [a, b] = [Math.max(0, crossings[k][0]), Math.min(width, crossings[k + 1][0])];
        for (let px = Math.floor(a); px < b; px += 1) {
          const part = Math.min(b, px + 1) - Math.max(a, px);
          if (part > 0) {
            cover[px] += part / ROWS;
            any = true;
          }
        }
      }
    }
    if (!any) continue;
    for (let px = 0; px < width; px += 1) {
      const alpha = Math.min(1, cover[px]);
      if (!alpha) continue;
      const at = (py * width + px) * 4;
      for (let k = 0; k < 3; k += 1) data[at + k] = Math.round(data[at + k] * (1 - alpha) + colour[k] * alpha);
    }
  }
}

/// [text] in [font] at [size], its baseline at [y], from [x].
function write(picture, font, text, size, x, y, colour) {
  fill(picture, edgesOf(font, text, size, x, y), colour);
}

/// [text] broken into lines of at most [width] pixels at [size], whole
/// words; a word wider than a line is a line of its own.
export function lines(font, text, size, width) {
  const out = [];
  let line = "";
  for (const word of String(text).replace(/[ \t\r\n]+/g, " ").trim().split(" ")) {
    const next = line ? `${line} ${word}` : word;
    if (line && measure(font, next, size) > width) {
      out.push(line);
      line = word;
    } else line = next;
  }
  if (line) out.push(line);
  return out;
}

// ---------------------------------------------------------------------------
// A model's picture, read from its PNG.

/// [bytes] (a PNG of 8 bits a sample, not interlaced: what the app and
/// api/_flatlay.js pngOf write) as {width, height, data} RGBA, or null.
export function pictureOfPng(bytes) {
  const view = Buffer.from(bytes);
  if (view.length < 33 || view.readUInt32BE(0) !== 0x89504e47) return null;
  let at = 8;
  let head = null;
  let palette = null;
  let clear = null;
  const parts = [];
  while (at + 8 <= view.length) {
    const length = view.readUInt32BE(at);
    const type = view.toString("ascii", at + 4, at + 8);
    const body = view.subarray(at + 8, at + 8 + length);
    if (type === "IHDR") head = { width: body.readUInt32BE(0), height: body.readUInt32BE(4), depth: body[8], kind: body[9], laced: body[12] };
    else if (type === "PLTE") palette = body;
    else if (type === "tRNS") clear = body;
    else if (type === "IDAT") parts.push(body);
    else if (type === "IEND") break;
    at += 12 + length;
  }
  const channels = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[head?.kind];
  if (!head || head.depth !== 8 || head.laced || !channels) return null;
  const { width, height } = head;
  let raw;
  try {
    raw = inflateSync(Buffer.concat(parts));
  } catch {
    return null;
  }
  const stride = width * channels;
  if (raw.length < (stride + 1) * height) return null;
  const data = new Uint8Array(width * height * 4);
  let above = new Uint8Array(stride);
  for (let y = 0; y < height; y += 1) {
    const filter = raw[y * (stride + 1)];
    const row = new Uint8Array(stride);
    for (let i = 0; i < stride; i += 1) {
      const x = raw[y * (stride + 1) + 1 + i];
      const a = i >= channels ? row[i - channels] : 0;
      const b = above[i];
      const c = i >= channels ? above[i - channels] : 0;
      const p = a + b - c;
      const nearest = Math.abs(p - a) <= Math.abs(p - b) && Math.abs(p - a) <= Math.abs(p - c) ? a : Math.abs(p - b) <= Math.abs(p - c) ? b : c;
      row[i] = (x + [0, a, b, (a + b) >> 1, nearest][filter]) & 0xff;
    }
    for (let x = 0; x < width; x += 1) {
      const to = (y * width + x) * 4;
      const from = x * channels;
      if (head.kind === 6) data.set(row.subarray(from, from + 4), to);
      else if (head.kind === 2) data.set([row[from], row[from + 1], row[from + 2], 255], to);
      else if (head.kind === 4) data.set([row[from], row[from], row[from], row[from + 1]], to);
      else if (head.kind === 0) data.set([row[from], row[from], row[from], 255], to);
      else {
        const k = row[from];
        data.set([palette?.[k * 3] ?? 0, palette?.[k * 3 + 1] ?? 0, palette?.[k * 3 + 2] ?? 0, clear && k < clear.length ? clear[k] : 255], to);
      }
    }
    above = row;
  }
  return { width, height, data };
}

/// [from] laid into [into] within the box [x, y, w, h], whole and centred,
/// each pixel the mean of those it covers.
function lay(into, from, [x, y, w, h]) {
  const scale = Math.min(w / from.width, h / from.height);
  const [dw, dh] = [Math.round(from.width * scale), Math.round(from.height * scale)];
  const [left, top] = [x + Math.round((w - dw) / 2), y + Math.round((h - dh) / 2)];
  for (let dy = 0; dy < dh; dy += 1) {
    const [sy0, sy1] = [Math.floor(dy / scale), Math.max(Math.floor(dy / scale) + 1, Math.floor((dy + 1) / scale))];
    for (let dx = 0; dx < dw; dx += 1) {
      const [sx0, sx1] = [Math.floor(dx / scale), Math.max(Math.floor(dx / scale) + 1, Math.floor((dx + 1) / scale))];
      const sum = [0, 0, 0, 0];
      let n = 0;
      for (let sy = sy0; sy < Math.min(sy1, from.height); sy += 1) {
        for (let sx = sx0; sx < Math.min(sx1, from.width); sx += 1) {
          const at = (sy * from.width + sx) * 4;
          const alpha = from.data[at + 3] / 255;
          for (let k = 0; k < 3; k += 1) sum[k] += from.data[at + k] * alpha;
          sum[3] += alpha;
          n += 1;
        }
      }
      if (!n || !sum[3]) continue;
      const alpha = sum[3] / n;
      const to = ((top + dy) * into.width + left + dx) * 4;
      for (let k = 0; k < 3; k += 1) into.data[to + k] = Math.round(into.data[to + k] * (1 - alpha) + (sum[k] / sum[3]) * alpha);
    }
  }
}

/// A rectangle with rounded corners filled in [colour].
function box(picture, [x, y, w, h], radius, colour) {
  const { width, data } = picture;
  for (let py = y; py < y + h; py += 1) {
    for (let px = x; px < x + w; px += 1) {
      const cx = Math.min(Math.max(px + 0.5, x + radius), x + w - radius);
      const cy = Math.min(Math.max(py + 0.5, y + radius), y + h - radius);
      const alpha = Math.max(0, Math.min(1, radius + 0.5 - Math.hypot(px + 0.5 - cx, py + 0.5 - cy)));
      const at = (py * width + px) * 4;
      for (let k = 0; k < 3; k += 1) data[at + k] = Math.round(data[at + k] * (1 - alpha) + colour[k] * alpha);
    }
  }
}

// ---------------------------------------------------------------------------
// The card.

/// The card of a challenge: [kind] its words over the title ("Building
/// challenge"), [title], [days] said in the page's language, [picture] its
/// model's ({width, height, data}) or null. {width, height, data} RGBA.
export function drawCard({ kind, title, days, picture = null }) {
  const bold = fontNamed("Bold");
  const regular = fontNamed("Regular") || bold;
  const card = { width: CARD_WIDTH, height: CARD_HEIGHT, data: new Uint8Array(CARD_WIDTH * CARD_HEIGHT * 4) };
  for (let i = 0; i < CARD_WIDTH * CARD_HEIGHT; i += 1) card.data.set([...BG, 255], i * 4);
  // The model on the renders' ground, the right of the card.
  const split = picture ? 620 : CARD_WIDTH;
  if (picture) {
    // The picture whole across the panel, and above and below it its own
    // ground carried on from its first and last rows (a model's picture is
    // drawn on the renders' ground), so it has no edge of its own.
    const into = [split, 0, CARD_WIDTH - split, CARD_HEIGHT];
    const scale = Math.min(into[2] / picture.width, into[3] / picture.height);
    const top = Math.round((CARD_HEIGHT - picture.height * scale) / 2);
    const edge = (row) => {
      const at = row * picture.width * 4;
      const alpha = picture.data[at + 3] / 255;
      return alpha > 0.5 ? [picture.data[at], picture.data[at + 1], picture.data[at + 2]] : null;
    };
    const [above, below] = [edge(0), edge(picture.height - 1)];
    for (let y = 0; y < CARD_HEIGHT; y += 1) {
      const t = y / (CARD_HEIGHT - 1);
      const colour = (y < top ? above : y >= CARD_HEIGHT - top ? below : null)
        || GROUND_TOP.map((one, k) => Math.round(one + (GROUND_FOOT[k] - one) * t));
      for (let x = split; x < CARD_WIDTH; x += 1) card.data.set([...colour, 255], (y * CARD_WIDTH + x) * 4);
    }
    lay(card, picture, into);
  }
  if (!bold) return card;
  const left = 72;
  const room = split - left - 56;
  // The site's mark: its yellow chip and its name.
  box(card, [left, 64, 40, 40], 10, ACCENT);
  write(card, bold, "Brickworks", 34, left + 56, 97, INK);
  // What it is, then its title as large as fits in four lines, then its days.
  write(card, bold, kind, 30, left, 196, ACCENT_INK);
  let size = 76;
  let said = lines(bold, title, size, room);
  while ((said.length > 3 || said.some((line) => measure(bold, line, size) > room)) && size > 44) {
    size -= 4;
    said = lines(bold, title, size, room);
  }
  said = said.slice(0, 4);
  const step = Math.round(size * 1.12);
  let y = 196 + 24 + size;
  for (const line of said) {
    write(card, bold, line, size, left, y, INK);
    y += step;
  }
  write(card, regular, days, 32, left, Math.min(CARD_HEIGHT - 64, y + 28), INK_SOFT);
  return card;
}
