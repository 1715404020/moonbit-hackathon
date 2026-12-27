// Tiny zero-dependency static server for the browser demo.
//
//   node scripts/build-web.mjs   # build web/webdemo.wasm
//   node scripts/serve-web.mjs   # http://127.0.0.1:8765/
//
// Binds to loopback only. Serves web/ and exposes the release wasm artifact
// under /_build/ for local development without copying.

import { createServer } from "node:http";
import { readFile, stat } from "node:fs/promises";
import { extname, join, normalize, resolve, sep } from "node:path";
import { dirname } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const port = Number(process.env.PORT || 8765);
const host = "127.0.0.1";

const TYPES = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".mjs": "text/javascript; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".wasm": "application/wasm",
  ".svg": "image/svg+xml",
  ".png": "image/png",
};

const server = createServer(async (req, res) => {
  try {
    const url = new URL(req.url, `http://${host}:${port}`);
    let rel = decodeURIComponent(url.pathname);
    // Redirect the root so the page's relative asset URLs resolve under /web/.
    if (rel === "/" || rel === "/web") {
      res.writeHead(302, { location: "/web/" }).end();
      return;
    }
    if (rel === "/web/") rel = "/web/index.html";
    // Map the release artifact for local runs where web/webdemo.wasm is absent.
    if (rel === "/webdemo.wasm") {
      const candidate = join(
        root,
        "_build/wasm-gc/release/build/webdemo/webdemo.wasm",
      );
      try {
        await stat(candidate);
        rel = "/_build/wasm-gc/release/build/webdemo/webdemo.wasm";
      } catch {
        // fall through, 404 below
      }
    }
    const target = normalize(join(root, rel));
    if (target !== root && !target.startsWith(root + sep)) {
      res.writeHead(403).end("forbidden");
      return;
    }
    const body = await readFile(target);
    res.writeHead(200, {
      "content-type": TYPES[extname(target)] || "application/octet-stream",
      "cache-control": "no-store",
      "x-content-type-options": "nosniff",
    });
    res.end(body);
  } catch {
    res.writeHead(404, { "content-type": "text/plain; charset=utf-8" });
    res.end("not found");
  }
});

server.listen(port, host, () => {
  console.log(`MBT DataKit demo: http://${host}:${port}/`);
});
