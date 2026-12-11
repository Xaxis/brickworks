// A model's page picture at the screen's size (pagecache, 2026-12-05): its
// cut-out, the PNG its app made (1200 x 630, with nothing behind the model,
// ~240 KB), as a WebP as wide as a screen asks (WIDTHS), its transparency
// kept, so the theme's own ground shows behind it as before. At 1200 px it
// is ~35 KB, at 600 px ~18 KB: a phone's first screen waited on 240 KB.
//
// Made when it is first asked (/m/X.cutout.webp?w=W&at=T), then kept by the
// CDN and by browsers (api/share.js CUTOUT_CACHE): its address says which
// upload it is (at=, its model's updated_at), so a new publish is a new
// address. libwebp's encoder runs in WebAssembly (api/_webp_enc.js), loaded
// only here; the PNG is read by api/_photo.js, every chunk checked.

import { decodePicture } from "./_photo.js";
// The card's copies' widths, which the cards' srcset names (web/card.js).
import { THUMB_WIDTHS } from "./_card.js";

/// The widths it is made at: the page's srcset names these two, and a
/// width not among them is refused, so nobody can make the server encode
/// at every width there is.
export const WIDTHS = [600, 1200];
/// libwebp's quality (0-100) for the colour; the transparency is kept
/// losslessly (alpha_quality 100), so its edge is the cut-out's own.
const QUALITY = 80;
/// The most bytes of PNG it reads: the cut-out is ~240 KB.
const MOST_PNG = 4 * 1024 * 1024;
/// The most bytes of a model's small picture it reads (api/share.js
/// MAX_THUMB_BYTES, what an upload may be).
const MOST_THUMB = 64 * 1024;

let encoder = null;

/// libwebp's encoder, made once a function instance.
async function webpEncoder() {
  if (!encoder) {
    encoder = (async () => {
      const [{ default: factory }, { WEBP_ENC_WASM }] = await Promise.all([import("./_webp_enc.js"), import("./_webp_enc_wasm.js")]);
      return factory({ wasmBinary: Buffer.from(WEBP_ENC_WASM, "base64"), print: () => {}, printErr: () => {} });
    })().catch((trouble) => {
      encoder = null;
      throw trouble;
    });
  }
  return encoder;
}

/// [image] ({width, height, data: RGBA}) made [w] wide, its height in
/// proportion: each new pixel the average of those it covers, weighted by
/// their opacity, so a transparent pixel's colour never bleeds into the
/// edge. Never made wider than it is.
export function shrink(image, w) {
  if (w >= image.width) return image;
  const h = Math.max(1, Math.round((image.height * w) / image.width));
  const out = new Uint8ClampedArray(w * h * 4);
  const sx = image.width / w;
  const sy = image.height / h;
  const src = image.data;
  for (let y = 0; y < h; y += 1) {
    const y0 = y * sy;
    const y1 = Math.min(image.height, y0 + sy);
    for (let x = 0; x < w; x += 1) {
      const x0 = x * sx;
      const x1 = Math.min(image.width, x0 + sx);
      let r = 0;
      let g = 0;
      let b = 0;
      let a = 0;
      let area = 0;
      for (let py = Math.floor(y0); py < y1; py += 1) {
        const wy = Math.min(py + 1, y1) - Math.max(py, y0);
        if (wy <= 0) continue;
        for (let px = Math.floor(x0); px < x1; px += 1) {
          const wx = Math.min(px + 1, x1) - Math.max(px, x0);
          if (wx <= 0) continue;
          const weight = wx * wy;
          const at = (py * image.width + px) * 4;
          const alpha = src[at + 3] * weight;
          r += src[at] * alpha;
          g += src[at + 1] * alpha;
          b += src[at + 2] * alpha;
          a += alpha;
          area += weight;
        }
      }
      const to = (y * w + x) * 4;
      if (a > 0) {
        out[to] = r / a;
        out[to + 1] = g / a;
        out[to + 2] = b / a;
      }
      out[to + 3] = area > 0 ? a / area : 0;
    }
  }
  return { width: w, height: h, data: out };
}

/// The cut-out [png] (its bytes) as a WebP [w] wide (one of WIDTHS): a
/// Buffer. Throws on a PNG it cannot read or an encoder that fails; the
/// caller then gives the PNG itself.
export async function cutoutWebp(png, w) {
  if (!WIDTHS.includes(w)) throw new Error(`a width of ${WIDTHS.join(" or ")}`);
  return encodeWebp(shrink(await decodePicture(png, "image/png", MOST_PNG), w));
}

/// A model's small picture [webp] (its bytes, the app's 480 x 360 WebP) as
/// a WebP [w] wide (one of web/card.js THUMB_WIDTHS), its shape and any
/// clear ground kept: a card's copy at the width a grid draws it (seo2).
/// Throws on one it cannot read, a width not among them, or an encoder that
/// fails.
export async function thumbWebp(webp, w) {
  if (!THUMB_WIDTHS.includes(w)) throw new Error(`a width of ${THUMB_WIDTHS.join(" or ")}`);
  return encodeWebp(shrink(await decodePicture(webp, "image/webp", MOST_THUMB), w));
}

/// [made] ({width, height, data: RGBA}) as a lossy WebP at QUALITY, its
/// transparency kept losslessly: a Buffer.
async function encodeWebp(made) {
  const module = await webpEncoder();
  const data = made.data instanceof Uint8ClampedArray ? made.data : new Uint8ClampedArray(made.data.buffer, made.data.byteOffset, made.data.length);
  const result = module.encode(data, made.width, made.height, {
    quality: QUALITY, target_size: 0, target_PSNR: 0, method: 4, sns_strength: 50, filter_strength: 60,
    filter_sharpness: 0, filter_type: 1, partitions: 0, segments: 4, pass: 1, show_compressed: 0, preprocessing: 0,
    autofilter: 0, partition_limit: 0, alpha_compression: 1, alpha_filtering: 1, alpha_quality: 100, lossless: 0,
    exact: 0, image_hint: 0, emulate_jpeg_size: 0, thread_level: 0, low_memory: 0, near_lossless: 100,
    use_delta_palette: 0, use_sharp_yuv: 0 });
  if (!result || !result.length) throw new Error("the WebP encoder made nothing");
  return Buffer.from(result.buffer, result.byteOffset, result.length);
}
