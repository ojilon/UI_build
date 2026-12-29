// Dev server for the web test harness (Node >= 22, type stripping on).
// Serves the built harness and regenerates nothing: scene.json in this
// directory is produced by the Odin core (`odin run ../examples/scene_dump`)
// and committed, so the harness previews exactly what Odin lays out.
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { extname, join, normalize } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL(".", import.meta.url));
const port = Number(process.env.PORT ?? "5173");

const MIME: Record<string, string> = {
  ".html": "text/html; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".css": "text/css; charset=utf-8",
};

const server = createServer(async (req, res) => {
  try {
    const url = new URL(req.url ?? "/", "http://localhost");
    let path = decodeURIComponent(url.pathname);
    if (path === "/") path = "/index.html";

    // Tiny IPC stub so the typed client round-trips in dev (Counter.get).
    if (path.startsWith("/ipc/")) {
      const method = path.slice("/ipc/".length);
      const body = method === "Counter.get" ? "0" : "0";
      res.writeHead(200, { "content-type": "application/json" });
      res.end(body);
      return;
    }

    const file = join(root, normalize(path).replace(/^(\.\.[/\\])+/, ""));
    const data = await readFile(file);
    res.writeHead(200, { "content-type": MIME[extname(file)] ?? "application/octet-stream" });
    res.end(data);
  } catch {
    res.writeHead(404, { "content-type": "text/plain" });
    res.end("not found — did you run `npm run build`?");
  }
});

server.listen(port, "0.0.0.0", () => {
  console.log(`uibuild webtest: http://localhost:${port} (bound 0.0.0.0)`);
});
