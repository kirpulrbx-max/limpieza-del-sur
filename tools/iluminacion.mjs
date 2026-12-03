// Ordena y limpia los bombillos del catálogo. Se corre después de merge.mjs:
//   node iluminacion.mjs
// - Elimina los bombillos que no son Kingsbright ni Amanerluz (en cualquier categoría).
// - Pasa todo lo recargable a la sección "Recargables" y los reflectores a "Reflectores".
// - En "Iluminación y pilas" pone primero los bombillos Amanerluz, después los Kingsbright,
//   después todos los reflectores y al final el resto, sin cambiar el orden dentro de cada grupo.
import fs from "fs";
const FILE = "../productos.js";
const src = fs.readFileSync(FILE, "utf8");
const window = {}; eval(src);
const all = window.PRODUCTOS;

const CAT = "Iluminación y pilas";
const isBulb = p => /^bombillo/i.test(p.n);
const brand = p => /kingsbright/i.test(p.n) ? "K" : /amanerluz/i.test(p.n) ? "A" : "";

// Productos de iluminación que estaban en otras secciones (incluye los socates)
const MOVE = {
  "C-0004": "Lámparas", "C-0005": "Lámparas", "C-0006": "Lámparas",
  "C-0007": "Iluminación recargable", "C-0008": "Iluminación recargable",
  "B-0011": "Lámparas de mesa", "B-0012": "Lámparas de mesa", "B-0013": "Lámparas de mesa",
  "B-0014": "Lámparas de mesa", "B-0015": "Lámparas de mesa", "B-0016": "Lámparas de mesa",
  "B-0017": "Lámparas de mesa", "B-0018": "Lámparas de mesa", "B-0019": "Lámparas de mesa",
  "B-0472": "Lámparas de mesa",
  "F-0031": "Socates", "G-0107": "Socates", "G-0108": "Socates", "G-0125": "Socates",
  "G-0126": "Socates", "G-0116": "Socates", "C-0271": "Socates",
  "A-0025": "Pilas", "A-0026": "Pilas", "A-0027": "Pilas", "A-0028": "Pilas", "A-0029": "Pilas",
  "A-0030": "Pilas", "A-0031": "Pilas", "A-0032": "Pilas", "A-0033": "Pilas", "A-0034": "Pilas",
  "A-0035": "Pilas", "A-0511": "Pilas",
};
for (const p of all) {
  p.n = p.n.replace(/\bAmerluz\b/g, "Amanerluz");
  if (MOVE[p.id]) { p.cat = CAT; p.sub = MOVE[p.id]; }
  // los kits de faro tienen el mismo nombre: se distinguen por el tipo de base (H1, H4, 9005...)
  const base = /^Kit de bombillo LED para faro/.test(p.n) && /^KB-(?:T15|L6S)-(\w+)$/.exec(p.c);
  if (base && !p.n.includes(`(${base[1]})`)) p.n += ` (${base[1]})`;
}
// Quitados a pedido: lámparas (menos las superficiales Kingsbright y las de manzana), lámparas de mesa,
// bombillos decorativos, rieles, cintas LED, iluminación automotriz, socates (menos la caja de 400)
// las lámparas recargables largas LED 40W y 60W, las pilas que no son Kodak ni Energizer,
// los bombillos Amanerluz 5W (E14/E27) y 9W (E27), el bombillo LED rojo Amanerluz, los reflectores
// universales 50W, KB-RUF50, KB-RLH100, KB-RLH200 y las farolas Amanerluz ZDLD-200W y XFLD-50W.
const QUITAR = new Set(["C-0002","C-0003","K-0091","K-0108","K-0109","G-0007","G-0008","G-0004","G-0005","G-0006","G-0062","A-0025","A-0026","A-0027","A-0028","A-0029","A-0030","A-0031","A-0032","A-0033","A-0034","A-0035","A-0511","K-0052", "K-0053", "K-0054", "K-0055", "K-0056", "K-0057", "K-0058", "K-0059", "K-0060", "K-0061", "K-0062", "K-0063", "K-0064", "K-0065", "K-0066", "K-0067", "K-0118", "K-0119", "K-0121", "K-0122", "G-0009", "G-0010", "G-0011", "G-0012", "G-0013", "G-0014", "G-0027", "G-0028", "G-0029", "G-0035", "G-0036", "G-0037", "G-0042", "G-0043", "G-0044", "G-0045", "G-0046", "C-0004", "C-0005", "C-0006", "G-0051", "G-0052", "G-0053", "G-0054", "G-0055", "G-0056", "G-0057", "K-0068", "K-0069", "K-0070", "K-0071", "K-0072", "K-0073", "K-0074", "K-0075", "K-0076", "K-0077", "K-0078", "K-0079", "K-0080", "K-0081", "K-0082", "K-0083", "K-0084", "K-0085", "K-0086", "K-0087", "K-0088", "K-0089", "K-0090", "G-0107", "G-0108", "G-0116", "G-0125", "G-0126", "C-0271", "B-0011", "B-0012", "B-0013", "B-0014", "B-0015", "B-0016", "B-0019", "B-0017", "B-0018", "C-0007", "C-0008"]);
const removed = all.filter(p => (isBulb(p) && !brand(p)) || QUITAR.has(p.id));
const list = all.filter(p => !removed.includes(p));

// orden de los Kingsbright: bombillos normales, decorativos y recargables
const subRank = { "Bombillos": 0, "Bombillos decorativos": 1, "Iluminación recargable": 2 };
const group = p =>
  isBulb(p) && brand(p) === "A" ? 0 :
  isBulb(p) && brand(p) === "K" ? 1 :
  p.sub === "Reflectores" || /^reflector/i.test(p.n) ? 2 : 3;
// en el resto, cada subcategoría queda junta (en el orden en que aparece primero)
const inCat = list.filter(p => p.cat === CAT);
const subFirst = new Map();
inCat.forEach((p, i) => { if (!subFirst.has(p.sub)) subFirst.set(p.sub, i); });
const ilum = inCat
  .map((p, i) => ({ p, i }))
  .sort((a, b) => group(a.p) - group(b.p) ||
    // dentro de los bombillos, primero los que tienen precio
    (group(a.p) <= 1 ? (a.p.pr == null) - (b.p.pr == null) : 0) ||
    (group(a.p) === 1 ? (subRank[a.p.sub] ?? 9) - (subRank[b.p.sub] ?? 9) : 0) ||
    (group(a.p) === 3 ? subFirst.get(a.p.sub) - subFirst.get(b.p.sub) : 0) || a.i - b.i)
  .map(x => x.p);

// secciones propias: Recargables (todo lo recargable) y Reflectores (el resto de los reflectores).
// Van justo después de Iluminación, con los productos con precio primero.
const NEW = ["Reflectores", "Recargables"];
for (const p of [...inCat, ...list.filter(p => NEW.includes(p.cat))]) {
  if (/recargable/i.test(p.n) || p.sub === "Iluminación recargable" || p.cat === "Recargables") {
    p.cat = "Recargables";
    p.sub = /^ventilador/i.test(p.n) ? "Ventiladores" : /^bombillo/i.test(p.n) ? "Bombillos" : /^linterna/i.test(p.n) ? "Linternas" : /^reflector/i.test(p.n) ? "Reflectores" : "Lámparas";
  } else if (p.sub === "Reflectores" || /^reflector/i.test(p.n) || p.cat === "Reflectores") {
    p.cat = "Reflectores";
    p.sub = /solar/i.test(p.n) ? "Solares" : /socate/i.test(p.n) ? "De socate" : "LED";
  }
}
const byPrice = a => a.map((p, i) => ({ p, i })).sort((a, b) => (a.p.pr == null) - (b.p.pr == null) || a.i - b.i).map(x => x.p);
const blocks = [ilum.filter(p => p.cat === CAT), ...NEW.map(c => byPrice([...ilum, ...list].filter((p, i, a) => p.cat === c && a.indexOf(p) === i)))];
const first = list.findIndex(p => p.cat === CAT || NEW.includes(p.cat));
const rest = list.filter(p => p.cat !== CAT && !NEW.includes(p.cat));
const out = [...rest.slice(0, first), ...blocks.flat(), ...rest.slice(first)];

const head = src.slice(0, src.indexOf("\n"));
fs.writeFileSync(FILE, `${head}\nwindow.PRODUCTOS = ${JSON.stringify(out).replace(/\},\{/g, "},\n{")};\n`);
const used = new Set(out.map(p => p.img));
for (const p of removed) if (!used.has(p.img) && fs.existsSync(`../${p.img}`)) fs.unlinkSync(`../${p.img}`);
console.log("eliminados:", removed.map(p => `${p.id} ${p.n}`));
console.log("total:", out.length);
