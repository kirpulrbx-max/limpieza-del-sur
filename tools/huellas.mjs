// node huellas.mjs  -> genera caja/huellas.json y caja/huellas.bin
// Calcula la "huella" de cada foto del catálogo (img/) para que la caja reconozca
// los productos desde el primer día, antes de enseñarle fotos tomadas en la tienda.
// Requiere Playwright con Chromium (npm install playwright && npx playwright install chromium).
// Hay que volver a correrlo cuando se agregan productos o fotos nuevas.
import fs from "fs";
import path from "path";
import http from "http";
import { createRequire } from "module";
import { fileURLToPath } from "url";

const require = createRequire(import.meta.url);
const { chromium } = require("playwright");
const raiz = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");

// Lista de fotos usadas por productos.js
const window = {};
new Function("window", fs.readFileSync(path.join(raiz, "productos.js"), "utf8"))(window);
const imgs = [...new Set(window.PRODUCTOS.map((p) => p.img).filter(Boolean))]
  .filter((f) => fs.existsSync(path.join(raiz, f)));
console.log(imgs.length, "fotos");

const tipos = { ".html": "text/html", ".js": "text/javascript", ".json": "application/json", ".jpg": "image/jpeg", ".png": "image/png" };
const srv = http.createServer((req, res) => {
  const p = decodeURIComponent(new URL(req.url, "http://x").pathname);
  if (p === "/") { res.writeHead(200, { "content-type": "text/html" }); return res.end("<!doctype html><body></body>"); }
  const f = path.join(raiz, path.normalize(p));
  if (!f.startsWith(raiz) || !fs.existsSync(f)) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { "content-type": tipos[path.extname(f)] || "application/octet-stream" });
  fs.createReadStream(f).pipe(res);
}).listen(0);
const url = `http://localhost:${srv.address().port}/`;

const nav = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const pag = await nav.newPage();
await pag.goto(url);
await pag.addScriptTag({ url: url + "caja/vendor/tf.min.js" });
await pag.addScriptTag({ url: url + "caja/vision.js" });
await pag.evaluate(async (u) => { await Vision.cargar(u + "caja/"); }, url);
console.log("modelo listo, motor:", await pag.evaluate(() => tf.getBackend()));

const DIM = 1280;
const bin = Buffer.alloc(imgs.length * DIM);
const t0 = Date.now();
for (let i = 0; i < imgs.length; i += 20) {
  const lote = imgs.slice(i, i + 20);
  const res = await pag.evaluate(async (lista) => {
    const out = [];
    for (const src of lista) {
      const im = new Image();
      im.src = "/" + src;
      await im.decode();
      out.push(Array.from(Vision.aBytes(Vision.huella(im, 1))));
    }
    return out;
  }, lote);
  res.forEach((q, j) => bin.set(q, (i + j) * DIM));
  process.stdout.write(`\r${Math.min(i + 20, imgs.length)}/${imgs.length}  ${((Date.now() - t0) / 1000).toFixed(0)}s`);
}
console.log();
await nav.close();
srv.close();

fs.writeFileSync(path.join(raiz, "caja/huellas.bin"), bin);
fs.writeFileSync(path.join(raiz, "caja/huellas.json"), JSON.stringify({ dim: DIM, imgs }));
console.log("listo: caja/huellas.bin", (bin.length / 1e6).toFixed(1), "MB");
