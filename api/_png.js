// A picture as a PNG's bytes, in plain JavaScript: the writer the site's drawn
// pictures share (api/_flatlay.js drawModel's, a challenge's card,
// api/_challenge_card.js), on its own so a card does not load the 3D packer
// the flat lays read parts with (seorender).
import { deflateSync } from "node:zlib";

/// [picture] ({width, height, data} as RGBA) as a PNG's bytes: what a
/// published model's picture is (api/share.js keeps it as <id>.png). One
/// drawn [clear] keeps its alpha (RGBA); any other is RGB. [level] is
/// zlib's: 9, the smallest, for a picture drawn once and kept; a link card
/// drawn on a request asks 6 (a tenth of the time, 3% larger).
export function pngOf(picture, level = 9) {
  const { width, height, data } = picture;
  const k4 = picture.clear ? 4 : 3;
  // Each row as it differs from the one above (PNG's Up filter): the ground
  // is the same across a row and changes slowly down, so it packs small.
  const rows = Buffer.alloc((width * k4 + 1) * height);
  for (let y = 0; y < height; y += 1) {
    const at = y * (width * k4 + 1);
    rows[at] = y ? 2 : 0;
    for (let x = 0; x < width; x += 1) {
      const from = (y * width + x) * 4;
      const above = from - width * 4;
      for (let k = 0; k < k4; k += 1) rows[at + 1 + x * k4 + k] = (data[from + k] - (y ? data[above + k] : 0)) & 0xff;
    }
  }
  const chunk = (type, body) => {
    const head = Buffer.alloc(8);
    head.writeUInt32BE(body.length, 0);
    head.write(type, 4, "ascii");
    const sum = Buffer.alloc(4);
    sum.writeUInt32BE(crc32(Buffer.concat([head.subarray(4), body])) >>> 0, 0);
    return Buffer.concat([head, body, sum]);
  };
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width, 0);
  header.writeUInt32BE(height, 4);
  header[8] = 8; // bits a sample
  header[9] = picture.clear ? 6 : 2; // RGBA or RGB
  return Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), chunk("IHDR", header),
    chunk("IDAT", deflateSync(rows, { level })), chunk("IEND", Buffer.alloc(0))]);
}

const CRC_TABLE = (() => {
  const table = new Int32Array(256);
  for (let n = 0; n < 256; n += 1) {
    let c = n;
    for (let k = 0; k < 8; k += 1) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c;
  }
  return table;
})();

function crc32(bytes) {
  let c = -1;
  for (let i = 0; i < bytes.length; i += 1) c = CRC_TABLE[(c ^ bytes[i]) & 0xff] ^ (c >>> 8);
  return c ^ -1;
}
