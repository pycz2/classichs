// Runs tools/pack_bench.gd in a web build in headless Chrome and prints what it prints (docs/perf/pack-storage.md).
// node tools/web_bench.mjs <the web export's folder> [port] [query: "bench" by default; "probe=match" for tools/fps_probe.gd]
// The export: godot --headless --path . --export-release "Web" <dir>/index.html && tools/web_finish.sh <dir>
import { spawn } from "node:child_process";
import { createServer } from "node:http";
import { readFile, mkdtemp, rm } from "node:fs/promises";
import { join, extname } from "node:path";
import { tmpdir } from "node:os";

const dir = process.argv[2];
const port = Number(process.argv[3] || 8791);
const query = process.argv[4] || "bench";
const types = { ".html": "text/html", ".js": "text/javascript", ".wasm": "application/wasm", ".pck": "application/octet-stream", ".png": "image/png", ".json": "application/json" };
const server = createServer(async (req, res) => {
  const path = decodeURIComponent(new URL(req.url, "http://x").pathname);
  try {
    const body = await readFile(join(dir, path === "/" ? "index.html" : path));
    res.writeHead(200, { "content-type": types[extname(path)] || "application/octet-stream" });
    res.end(body);
  } catch {
    res.writeHead(404);
    res.end();
  }
}).listen(port, "127.0.0.1");

const profile = await mkdtemp(join(tmpdir(), "chs-bench-chrome-"));
const chrome = spawn("/Applications/Google Chrome.app/Contents/MacOS/Google Chrome", ["--headless=new", `--remote-debugging-port=${port + 1000}`,
  `--user-data-dir=${profile}`, "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--no-first-run", "about:blank"], { stdio: "ignore" });
let tabs = null;
for (let i = 0; i < 100 && !tabs; i++) {
  await new Promise((r) => setTimeout(r, 200));
  tabs = await fetch(`http://127.0.0.1:${port + 1000}/json`).then((r) => r.json()).catch(() => null);
}
const ws = new WebSocket(tabs.find((t) => t.type === "page").webSocketDebuggerUrl);
let id = 0;
const send = (method, params = {}) => ws.send(JSON.stringify({ id: ++id, method, params }));
const started = Date.now();
const end = async (code) => {
  chrome.kill();
  server.close();
  await new Promise((r) => setTimeout(r, 500));
  await rm(profile, { recursive: true, force: true });
  process.exit(code);
};
ws.onopen = () => {
  send("Runtime.enable");
  send("Page.enable");
  send("Page.navigate", { url: `http://127.0.0.1:${port}/index.html?${query}` });
};
ws.onmessage = (e) => {
  const m = JSON.parse(e.data);
  if (m.method === "Runtime.consoleAPICalled") {
    const text = m.params.args.map((a) => a.value ?? a.description ?? "").join(" ");
    console.log(text);
    if (text.includes("pack_bench: done")) end(0);
  } else if (m.method === "Runtime.exceptionThrown") {
    console.log("exception:", m.params.exceptionDetails.text, m.params.exceptionDetails.exception?.description ?? "");
  }
};
setTimeout(() => {
  console.log(`no "pack_bench: done" in ${(Date.now() - started) / 1000} s`);
  end(1);
}, 900000);
