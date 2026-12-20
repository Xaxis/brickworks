// A directory served over http on a spare local port, for looking at the
// site's pages without deploying them.
//
// Not file://: the pages name their stylesheet and pictures from the root
// (/site.css, /img/…), because the 404 page is served at any depth and a
// relative name would resolve under whatever address was mistyped. Opened
// as files they would load unstyled, and a check of their layout would be
// measuring a page nobody sees.
//
//   const site = await serveDir("web");   // site.url is http://127.0.0.1:PORT
//   ...
//   site.close();
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { extname, join, normalize, resolve } from "node:path";

// What each file is sent as, as deploy.sh's Vercel sends it; the site's
// other local stand-ins serve by this table too. A module (.mjs, orangecheck's
// button) sent as anything else is refused by the browser.
export const TYPES = {
  ".html": "text/html; charset=utf-8", ".css": "text/css", ".js": "text/javascript", ".mjs": "text/javascript",
  ".json": "application/json", ".png": "image/png", ".webp": "image/webp",
  ".svg": "image/svg+xml", ".xml": "application/xml", ".txt": "text/plain",
  ".webmanifest": "application/manifest+json", ".mp4": "video/mp4",
};

/// [body] as [request] asks for it: a byte range where it asks for one, as the
/// CDN answers (the home's loop starts at its poster's frame by seeking there,
/// which a browser does only on a server that answers ranges), else the whole.
function send(request, response, body, type) {
  const range = /^bytes=(\d*)-(\d*)$/.exec(request.headers.range || "");
  const base = { "Content-Type": type, "Accept-Ranges": "bytes" };
  if (!range || (!range[1] && !range[2])) {
    response.writeHead(200, base);
    response.end(body);
    return;
  }
  const size = body.length;
  const start = range[1] ? Number(range[1]) : Math.max(0, size - Number(range[2]));
  const end = range[1] && range[2] ? Math.min(Number(range[2]), size - 1) : size - 1;
  if (start >= size || start > end) {
    response.writeHead(416, { "Content-Range": `bytes */${size}` }).end();
    return;
  }
  response.writeHead(206, { ...base, "Content-Range": `bytes ${start}-${end}/${size}`, "Content-Length": end - start + 1 });
  response.end(body.subarray(start, end + 1));
}

export async function serveDir(dir) {
  const root = resolve(dir);
  const server = createServer(async (request, response) => {
    let path = decodeURIComponent(new URL(request.url, "http://x").pathname);
    if (path.endsWith("/")) path += "index.html";
    // A watch page's address is its one file, as deploy.sh routes it (buildlive).
    const watch = /^(\/(?:de|fr|es))?\/live\/[A-Za-z0-9]{12}\/?$/.exec(path);
    if (watch) path = `${watch[1] || ""}/live.html`;
    // And a Build together link's own page (invitepage).
    const invite = /^(\/(?:de|fr|es))?\/together\/[A-Za-z0-9_-]{32}\/?$/.exec(path);
    if (invite) path = `${invite[1] || ""}/together.html`;
    const file = normalize(join(root, path));
    if (!file.startsWith(root)) { response.writeHead(403).end(); return; }
    for (const candidate of [file, file + ".html"]) {
      try {
        const body = await readFile(candidate);
        send(request, response, body, TYPES[extname(candidate)] || "application/octet-stream");
        return;
      } catch { /* the next candidate */ }
    }
    response.writeHead(404, { "Content-Type": "text/plain" }).end("not found");
  });
  await new Promise((done) => server.listen(0, "127.0.0.1", done));
  return { url: `http://127.0.0.1:${server.address().port}`, close: () => server.close() };
}
