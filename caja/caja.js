// Caja rápida: reconoce productos con la cámara del teléfono y suma la cuenta.
(function () {
  const $ = (s) => document.querySelector(s);
  const PRODS = window.PRODUCTOS || [];
  const porId = new Map(PRODS.map((p) => [p.id, p]));
  const MAX_FOTOS = 40; // fotos aprendidas por producto (se borran las más viejas)

  // ---------- Datos guardados en el teléfono ----------
  const LS = {
    get(k, d) { try { const v = JSON.parse(localStorage.getItem(k)); return v == null ? d : v; } catch (e) { return d; } },
    set(k, v) { localStorage.setItem(k, JSON.stringify(v)); },
  };
  const ajustes = Object.assign({ cajero: "", tasa: 0, umbral: 0.82, catalogo: true, sonido: true }, LS.get("caja.ajustes", {}));
  let precios = LS.get("caja.precios", {});
  let carrito = LS.get("caja.carrito", []); // [{id, c}]
  let ventas = LS.get("caja.ventas", []);
  const guardarAjustes = () => LS.set("caja.ajustes", ajustes);
  const guardarCarrito = () => LS.set("caja.carrito", carrito);

  // Fotos enseñadas: IndexedDB (cabe mucho más que en localStorage).
  const DB = {
    db: null,
    abrir() {
      return new Promise((ok, mal) => {
        const r = indexedDB.open("caja-rapida", 1);
        r.onupgradeneeded = () => r.result.createObjectStore("ejemplos", { keyPath: "id", autoIncrement: true });
        r.onsuccess = () => { DB.db = r.result; ok(); };
        r.onerror = () => mal(r.error);
      });
    },
    tx(modo, f) {
      return new Promise((ok, mal) => {
        const t = DB.db.transaction("ejemplos", modo);
        const res = f(t.objectStore("ejemplos"));
        t.oncomplete = () => ok(res && res.result);
        t.onerror = () => mal(t.error);
      });
    },
    todos() { return DB.tx("readonly", (s) => s.getAll()); },
    agregar(e) { return DB.tx("readwrite", (s) => s.add(e)); },
    borrar(id) { return DB.tx("readwrite", (s) => s.delete(id)); },
  };

  // ---------- Utilidades ----------
  const precio = (p) => (precios[p.id] != null ? precios[p.id] : p.pr != null ? p.pr : null);
  const usd = (n) => "$" + (Math.round(n * 100) / 100).toFixed(2);
  const bs = (n) => "Bs " + (n * ajustes.tasa).toLocaleString("es-VE", { minimumFractionDigits: 2, maximumFractionDigits: 2 });
  const quitarAcentos = (s) => (s || "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
  const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  const foto = (p) => (p && p.img ? `<img src="../${esc(p.img)}" alt="" loading="lazy">` : `<span class="sin-foto">📦</span>`);
  function avisar(txt, deshacer) {
    $("#avisoTxt").textContent = txt;
    $("#avisoBtn").hidden = !deshacer;
    $("#avisoBtn").onclick = () => { $("#aviso").hidden = true; deshacer && deshacer(); };
    $("#aviso").hidden = false;
    clearTimeout(avisar.t);
    avisar.t = setTimeout(() => ($("#aviso").hidden = true), deshacer ? 4500 : 2500);
  }
  let audio;
  function pitido() {
    navigator.vibrate && navigator.vibrate(40);
    if (!ajustes.sonido) return;
    try {
      audio = audio || new (window.AudioContext || window.webkitAudioContext)();
      const o = audio.createOscillator(), g = audio.createGain();
      o.frequency.value = 1320; g.gain.value = 0.12;
      o.connect(g); g.connect(audio.destination);
      o.start(); o.stop(audio.currentTime + 0.09);
    } catch (e) { /* sin sonido */ }
  }

  // ---------- Memoria del reconocimiento ----------
  let catVec = [], catPids = []; // huellas de las fotos del catálogo
  let tienda = []; // {id, pid, v, mini, t} fotos enseñadas en la tienda

  async function cargarCatalogo() {
    try {
      const [idx, bin] = await Promise.all([
        fetch("huellas.json").then((r) => r.json()),
        fetch("huellas.bin").then((r) => r.arrayBuffer()),
      ]);
      const bytes = new Uint8Array(bin);
      const pidsPorImg = new Map();
      for (const p of PRODS) if (p.img) (pidsPorImg.get(p.img) || pidsPorImg.set(p.img, []).get(p.img)).push(p.id);
      idx.imgs.forEach((img, i) => {
        const pids = pidsPorImg.get(img);
        if (!pids) return;
        catVec.push(Vision.deBytes(bytes.subarray(i * idx.dim, (i + 1) * idx.dim)));
        catPids.push(pids);
      });
    } catch (e) { console.warn("Sin huellas del catálogo", e); }
  }
  async function cargarTienda() {
    const todos = await DB.todos();
    tienda = todos.filter((e) => porId.has(e.pid)).map((e) => ({ ...e, v: Vision.deBytes(e.q) }));
  }
  async function aprender(pid, v, mini) {
    const e = { pid, q: Vision.aBytes(v), mini: mini || "", t: Date.now() };
    e.id = await DB.agregar(e);
    tienda.push({ ...e, v });
    const suyos = tienda.filter((x) => x.pid === pid).sort((a, b) => a.t - b.t);
    for (const viejo of suyos.slice(0, Math.max(0, suyos.length - MAX_FOTOS))) await olvidar(viejo.id);
    return e.id;
  }
  async function olvidar(id) {
    await DB.borrar(id);
    tienda = tienda.filter((e) => e.id !== id);
  }

  // Devuelve los productos más parecidos: [{pid, s, fuente}]
  function reconocer(v, cuantos) {
    const mejor = new Map();
    const poner = (pid, s, fuente) => { const m = mejor.get(pid); if (!m || s > m.s) mejor.set(pid, { pid, s, fuente }); };
    for (const e of tienda) poner(e.pid, Vision.similitud(v, e.v), "tienda");
    if (ajustes.catalogo) for (let i = 0; i < catVec.length; i++) {
      const s = Vision.similitud(v, catVec[i]);
      for (const pid of catPids[i]) poner(pid, s, "catalogo");
    }
    return [...mejor.values()].sort((a, b) => b.s - a.s).slice(0, cuantos || 6);
  }
  const seguro = (r) => r.length > 0 && r[0].fuente === "tienda" && r[0].s >= ajustes.umbral && r[0].s - (r[1] ? r[1].s : 0) >= 0.04;

  // ---------- Cámara ----------
  const video = $("#video");
  let camLista = false, camError = "";
  async function abrirCamara() {
    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
      camError = "Este navegador no deja usar la cámara. Abre la página con https:// en Chrome o Safari.";
      $("#camMsg").textContent = camError;
      return;
    }
    try {
      video.srcObject = await navigator.mediaDevices.getUserMedia({
        audio: false,
        video: { facingMode: { ideal: "environment" }, width: { ideal: 1280 }, height: { ideal: 720 } },
      });
      await video.play();
      camLista = true;
    } catch (e) {
      camError = "No se pudo abrir la cámara: dale permiso en el navegador y recarga. Puedes usar Buscar.";
      $("#camMsg").textContent = camError;
    }
  }
  // Fracción del lado corto del video que queda dentro del cuadro guía.
  function zoomGuia() {
    const cam = $("#cam").getBoundingClientRect(), g = $("#guia").getBoundingClientRect();
    const vw = video.videoWidth, vh = video.videoHeight;
    if (!vw) return 0.7;
    const escala = Math.max(cam.width / vw, cam.height / vh);
    return Math.min(1, g.width / escala / Math.min(vw, vh));
  }
  function capturar() {
    const z = zoomGuia();
    return { v: Vision.huella(video, z), mini: Vision.miniatura(video, z, 96) };
  }
  function destello() {
    $("#guia").classList.add("flash");
    setTimeout(() => $("#guia").classList.remove("flash"), 150);
  }

  // ---------- Carrito ----------
  let ultimoAgregado = null;
  function agregar(pid, cant) {
    const p = porId.get(pid);
    if (precio(p) == null) return pedirPrecio(p).then((ok) => ok && agregar(pid, cant));
    let it = carrito.find((x) => x.id === pid);
    if (it) { carrito.splice(carrito.indexOf(it), 1); it.c += cant || 1; } else it = { id: pid, c: cant || 1 };
    carrito.unshift(it);
    ultimoAgregado = pid;
    guardarCarrito(); pintarCarrito(); pitido();
    return Promise.resolve(true);
  }
  function quitarUno(pid) {
    const it = carrito.find((x) => x.id === pid);
    if (!it) return;
    it.c--;
    if (it.c <= 0) carrito = carrito.filter((x) => x !== it);
    guardarCarrito(); pintarCarrito();
  }
  function totales() {
    let t = 0, n = 0;
    for (const it of carrito) { const p = porId.get(it.id); t += (precio(p) || 0) * it.c; n += it.c; }
    return { t: Math.round(t * 100) / 100, n };
  }
  function pintarCarrito() {
    $("#carrito").innerHTML = carrito.map((it) => {
      const p = porId.get(it.id), pr = precio(p);
      return `<li class="item${it.id === ultimoAgregado ? " nuevo" : ""}" data-id="${esc(it.id)}">
        ${foto(p)}
        <div><div class="n">${esc(p.n)}</div>
          <div class="p">${usd(pr)} c/u · <button data-acc="precio">cambiar precio</button></div></div>
        <div class="der"><div class="cant"><button data-acc="menos" aria-label="Quitar uno">−</button><b>${it.c}</b><button data-acc="mas" aria-label="Agregar uno">+</button></div>
        <div class="sub">${usd(pr * it.c)}</div></div>
      </li>`;
    }).join("");
    ultimoAgregado = null;
    const { t, n } = totales();
    $("#vacio").hidden = carrito.length > 0;
    $("#totArt").textContent = n + (n === 1 ? " artículo" : " artículos");
    $("#totUsd").textContent = usd(t);
    $("#totBs").textContent = ajustes.tasa ? bs(t) : "";
    $("#cobrarBtn").disabled = !carrito.length;
  }
  $("#carrito").addEventListener("click", (ev) => {
    const b = ev.target.closest("button[data-acc]");
    if (!b) return;
    const pid = b.closest("li").dataset.id;
    if (b.dataset.acc === "mas") agregar(pid);
    else if (b.dataset.acc === "menos") quitarUno(pid);
    else if (b.dataset.acc === "precio") pedirPrecio(porId.get(pid)).then(pintarCarrito);
  });

  // ---------- Precio ----------
  function pedirPrecio(p) {
    return new Promise((ok) => {
      const d = $("#dlgPrecio");
      $("#precioNombre").textContent = p.n + (p.pr != null ? ` (catálogo: ${usd(p.pr)})` : "");
      $("#precioVal").value = precio(p) != null ? precio(p) : "";
      d.returnValue = "";
      d.onclose = () => {
        const v = parseFloat($("#precioVal").value);
        if (d.returnValue === "si" && v >= 0) {
          precios[p.id] = Math.round(v * 100) / 100;
          LS.set("caja.precios", precios);
          pintarPrecios();
          ok(true);
        } else ok(false);
      };
      d.showModal();
      $("#precioVal").select();
    });
  }

  // ---------- Escanear (Cobrar) ----------
  let ultimaHuella = null;
  async function escanear() {
    if (!camLista || !Vision) return;
    destello();
    const { v, mini } = capturar();
    ultimaHuella = { v, mini };
    const r = reconocer(v, 6);
    if (seguro(r)) {
      $("#sugerencias").hidden = true;
      const pid = r[0].pid;
      agregar(pid).then((ok) => ok && avisar("Agregado: " + porId.get(pid).n, () => quitarUno(pid)));
      return;
    }
    mostrarSugerencias(r);
  }
  function mostrarSugerencias(r) {
    $("#sugTitulo").textContent = r.length ? "¿Cuál es? Toca el correcto" : "Todavía no conozco productos: búscalo";
    $("#sugLista").innerHTML = r.map((x) => {
      const p = porId.get(x.pid), pr = precio(p);
      return `<button class="sug" data-id="${esc(x.pid)}">${foto(p)}
        <span class="n">${esc(p.n)}</span><span class="p">${pr != null ? usd(pr) : "sin precio"}</span>
        <span class="s">${Math.round(x.s * 100)}% · ${x.fuente === "tienda" ? "aprendido" : "catálogo"}</span></button>`;
    }).join("") + `<button class="sug otro" data-otro="1">🔎 No está aquí: buscar por nombre</button>`;
    $("#sugerencias").hidden = false;
  }
  // Elegir una sugerencia: se agrega y la caja aprende esa foto.
  async function elegido(pid) {
    $("#sugerencias").hidden = true;
    const h = ultimaHuella;
    const ok = await agregar(pid);
    if (!ok) return;
    let idEj = null;
    if (h) idEj = await aprender(pid, h.v, h.mini);
    pintarEnsenados();
    avisar("Agregado y aprendido: " + porId.get(pid).n, async () => {
      quitarUno(pid);
      if (idEj != null) { await olvidar(idEj); pintarEnsenados(); }
    });
  }
  $("#sugLista").addEventListener("click", (ev) => {
    const b = ev.target.closest("button");
    if (!b) return;
    if (b.dataset.otro) abrirBuscar("cobrar");
    else elegido(b.dataset.id);
  });
  $("#sugCerrar").onclick = () => ($("#sugerencias").hidden = true);

  // Modo automático: escanea solo cuando el producto se queda quieto en el cuadro.
  let auto = false, previo = null, quieto = 0, bloqueo = null, ocupado = false;
  $("#autoBtn").onclick = () => {
    auto = !auto;
    $("#autoBtn").setAttribute("aria-pressed", auto);
    $("#autoBtn").textContent = auto ? "Auto: sí" : "Auto: no";
    if (auto) bucleAuto();
    else mensajeCam();
  };
  async function bucleAuto() {
    while (auto) {
      await new Promise((r) => setTimeout(r, 450));
      if (!auto || ocupado || tab !== "cobrar" || !camLista || document.querySelector("dialog[open]")) continue;
      const { v, mini } = capturar();
      const s = previo ? Vision.similitud(v, previo) : 0;
      previo = v;
      if (bloqueo) { // espera a que retiren el producto anterior
        if (Vision.similitud(v, bloqueo) < 0.8) bloqueo = null;
        else { $("#camMsg").textContent = "Listo · pon el siguiente producto"; continue; }
      }
      quieto = s > 0.93 ? quieto + 1 : 0;
      $("#camMsg").textContent = quieto ? "Quieto… reconociendo" : "Auto: pon un producto en el cuadro";
      if (quieto < 2) continue;
      const r = reconocer(v, 6);
      ultimaHuella = { v, mini };
      if (seguro(r)) {
        destello();
        const pid = r[0].pid;
        await agregar(pid);
        avisar("Agregado: " + porId.get(pid).n, () => quitarUno(pid));
        bloqueo = v; quieto = 0;
      } else if (quieto === 4 && $("#sugerencias").hidden) {
        mostrarSugerencias(r);
        bloqueo = v;
      }
    }
  }
  function mensajeCam() {
    if (camError) return ($("#camMsg").textContent = camError);
    const n = new Set(tienda.map((e) => e.pid)).size;
    $("#camMsg").textContent = tab === "ensenar"
      ? (ensPid ? "Toca el botón azul para tomar fotos" : "Primero elige qué producto vas a enseñar")
      : n ? `Conozco ${n} producto${n === 1 ? "" : "s"} de la tienda · pon uno en el cuadro` : "Pon un producto en el cuadro y toca el botón";
  }

  $("#disparo").onclick = async () => {
    if (ocupado) return;
    ocupado = true;
    try { tab === "ensenar" ? await fotoEnsenar() : await escanear(); } finally { ocupado = false; }
  };

  // ---------- Buscar ----------
  let modoBuscar = "cobrar";
  function abrirBuscar(modo) {
    modoBuscar = modo;
    $("#buscarTitulo").textContent = modo === "ensenar" ? "¿Qué producto vas a enseñar?" : "Buscar producto";
    $("#buscarQ").value = "";
    pintarBusqueda();
    $("#dlgBuscar").showModal();
    setTimeout(() => $("#buscarQ").focus(), 50);
  }
  function pintarBusqueda() {
    const q = quitarAcentos($("#buscarQ").value.trim()).split(/\s+/).filter(Boolean);
    const conocidos = new Set(tienda.map((e) => e.pid));
    let lista = PRODS.filter((p) => {
      const t = quitarAcentos(p.n + " " + p.c + " " + (p.sub || "") + " " + (p.cat || ""));
      return q.every((w) => t.includes(w));
    });
    if (!q.length) lista = [...lista].sort((a, b) => conocidos.has(b.id) - conocidos.has(a.id));
    $("#buscarLista").innerHTML = lista.slice(0, 80).map((p) => {
      const pr = precio(p);
      return `<li><button data-id="${esc(p.id)}">${foto(p)}
        <span><span class="n">${esc(p.n)}</span><br><span class="c">${esc(p.c || p.sub || "")}${conocidos.has(p.id) ? " · ✓ aprendido" : ""}</span></span>
        <span class="p">${pr != null ? usd(pr) : ""}</span></button></li>`;
    }).join("") || `<li class="ayuda">No hay productos con ese nombre.</li>`;
  }
  $("#buscarQ").addEventListener("input", pintarBusqueda);
  $("#buscarLista").addEventListener("click", (ev) => {
    const b = ev.target.closest("button[data-id]");
    if (!b) return;
    $("#dlgBuscar").close();
    if (modoBuscar === "ensenar") elegirEnsenar(b.dataset.id);
    else if (!$("#sugerencias").hidden) elegido(b.dataset.id); // viene de "No está aquí": también aprende
    else agregar(b.dataset.id);
  });
  $("#buscarBtn").onclick = () => abrirBuscar(tab === "ensenar" ? "ensenar" : "cobrar");

  // ---------- Enseñar ----------
  let ensPid = null;
  function elegirEnsenar(pid) {
    ensPid = pid;
    pintarEnsenar();
    mensajeCam();
  }
  async function fotoEnsenar() {
    if (!ensPid) return abrirBuscar("ensenar");
    if (!camLista) return;
    destello();
    const { v, mini } = capturar();
    await aprender(ensPid, v, mini);
    pitido();
    pintarEnsenar();
    pintarEnsenados();
  }
  function pintarEnsenar() {
    const p = ensPid && porId.get(ensPid);
    const suyos = p ? tienda.filter((e) => e.pid === ensPid) : [];
    $("#ensProd").innerHTML = p
      ? `<div class="elegido">${foto(p)}<div><div class="n">${esc(p.n)}</div>
          <div class="c">${suyos.length} foto${suyos.length === 1 ? "" : "s"} aprendida${suyos.length === 1 ? "" : "s"}${suyos.length < 5 ? " · toma " + (5 - suyos.length) + " más" : " ✓"}</div></div>
          <button class="btn ghost" id="ensCambiar">Cambiar</button></div>`
      : `<button class="btn dark full" id="ensElegir">Elegir producto para enseñar</button>`;
    $("#ensFotos").innerHTML = suyos.map((e) => `<figure>${e.mini ? `<img src="${e.mini}" alt="">` : `<span class="sin-foto">📷</span>`}<button data-borrar="${e.id}" aria-label="Borrar foto">✕</button></figure>`).join("");
  }
  $("#ensProd").addEventListener("click", (ev) => { if (ev.target.closest("button")) abrirBuscar("ensenar"); });
  $("#ensFotos").addEventListener("click", async (ev) => {
    const b = ev.target.closest("button[data-borrar]");
    if (!b) return;
    await olvidar(+b.dataset.borrar);
    pintarEnsenar(); pintarEnsenados();
  });
  function pintarEnsenados() {
    const cuenta = new Map();
    for (const e of tienda) cuenta.set(e.pid, (cuenta.get(e.pid) || 0) + 1);
    $("#ensCuenta").textContent = cuenta.size ? `(${cuenta.size})` : "";
    $("#ensLista").innerHTML = [...cuenta].map(([pid, n]) => {
      const p = porId.get(pid), m = tienda.find((e) => e.pid === pid && e.mini);
      return `<li>${m ? `<img src="${m.mini}" alt="">` : foto(p)}<span>${esc(p.n)}<br><small>${n} foto${n === 1 ? "" : "s"}</small></span>
        <button data-id="${esc(pid)}" data-acc="ver">Más fotos</button><button data-id="${esc(pid)}" data-acc="borrar">Olvidar</button></li>`;
    }).join("") || `<li class="ayuda">Aún no hay productos enseñados.</li>`;
  }
  $("#ensLista").addEventListener("click", async (ev) => {
    const b = ev.target.closest("button[data-acc]");
    if (!b) return;
    const pid = b.dataset.id;
    if (b.dataset.acc === "ver") { elegirEnsenar(pid); window.scrollTo({ top: 0, behavior: "smooth" }); return; }
    if (!confirm("¿Olvidar todas las fotos de " + porId.get(pid).n + "?")) return;
    for (const e of tienda.filter((x) => x.pid === pid)) await olvidar(e.id);
    if (ensPid === pid) pintarEnsenar();
    pintarEnsenados();
  });

  // ---------- Cobro ----------
  let metodo = null;
  $("#cobrarBtn").onclick = () => {
    const { t } = totales();
    metodo = null;
    $("#cobroUsd").textContent = usd(t);
    $("#cobroBs").textContent = ajustes.tasa ? bs(t) : "Pon la tasa en Ajustes para ver el monto en Bs";
    document.querySelectorAll("#metodos button").forEach((b) => b.classList.remove("on"));
    $("#recibidoCampo").hidden = true;
    $("#recibido").value = "";
    $("#cambio").textContent = "";
    $("#confirmarCobro").disabled = true;
    $("#dlgCobro").showModal();
  };
  $("#metodos").addEventListener("click", (ev) => {
    const b = ev.target.closest("button");
    if (!b) return;
    metodo = b.dataset.m;
    document.querySelectorAll("#metodos button").forEach((x) => x.classList.toggle("on", x === b));
    const efectivo = metodo === "Efectivo $" || (metodo === "Efectivo Bs" && ajustes.tasa);
    $("#recibidoCampo").hidden = !efectivo;
    $("#recibidoLbl").textContent = metodo === "Efectivo Bs" ? "Recibido en Bs (para calcular el cambio)" : "Recibido en $ (para calcular el cambio)";
    $("#recibido").value = "";
    calcularCambio();
    $("#confirmarCobro").disabled = false;
    if (efectivo) $("#recibido").focus();
  });
  function calcularCambio() {
    const r = parseFloat($("#recibido").value), { t } = totales(), c = $("#cambio");
    c.className = "cambio";
    if (!(r > 0)) return (c.textContent = "");
    const total = metodo === "Efectivo Bs" ? t * ajustes.tasa : t;
    const dif = Math.round((r - total) * 100) / 100;
    const f = (n) => (metodo === "Efectivo Bs" ? "Bs " + n.toLocaleString("es-VE", { minimumFractionDigits: 2, maximumFractionDigits: 2 }) : usd(n));
    if (dif < 0) { c.classList.add("falta"); c.textContent = "Faltan " + f(-dif); }
    else c.textContent = "Cambio: " + f(dif) + (metodo === "Efectivo $" && ajustes.tasa && dif > 0 ? ` (${bs(dif)})` : "");
  }
  $("#recibido").addEventListener("input", calcularCambio);
  $("#confirmarCobro").onclick = () => {
    const { t } = totales();
    ventas.push({
      t: Date.now(), cajero: ajustes.cajero, metodo, total: t, tasa: ajustes.tasa || null,
      items: carrito.map((it) => { const p = porId.get(it.id); return { id: it.id, n: p.n, c: it.c, pr: precio(p) }; }),
    });
    LS.set("caja.ventas", ventas);
    carrito = []; guardarCarrito(); pintarCarrito(); pintarVentas();
    $("#sugerencias").hidden = true;
    $("#dlgCobro").close();
    avisar("Venta guardada: " + usd(t) + " · " + metodo);
  };

  // ---------- Ventas ----------
  const hoyIni = () => { const d = new Date(); d.setHours(0, 0, 0, 0); return d.getTime(); };
  function pintarVentas() {
    const hoy = ventas.filter((v) => v.t >= hoyIni());
    const porMetodo = {};
    for (const v of hoy) porMetodo[v.metodo] = (porMetodo[v.metodo] || 0) + v.total;
    const total = hoy.reduce((a, v) => a + v.total, 0);
    $("#resumen").innerHTML = `<div><small>Vendido hoy</small><b>${usd(total)}</b></div><div><small>Ventas hoy</small><b>${hoy.length}</b></div>` +
      Object.entries(porMetodo).map(([m, x]) => `<div><small>${esc(m)}</small><b>${usd(x)}</b></div>`).join("");
    $("#ventas").innerHTML = ventas.slice(-200).reverse().map((v) => {
      const d = new Date(v.t);
      return `<li><div class="cab"><span>${d.toLocaleDateString("es-VE")} ${d.toLocaleTimeString("es-VE", { hour: "2-digit", minute: "2-digit" })} · ${esc(v.metodo)}${v.cajero ? " · " + esc(v.cajero) : ""}</span><span>${usd(v.total)}</span></div>
        <div class="det">${v.items.map((i) => `${i.c}× ${esc(i.n)}`).join(" · ")}</div></li>`;
    }).join("") || `<li class="ayuda">Todavía no hay ventas.</li>`;
  }
  $("#csvBtn").onclick = () => {
    const filas = [["fecha", "hora", "cajero", "metodo", "producto", "codigo", "cantidad", "precio", "subtotal", "total_venta", "tasa"]];
    for (const v of ventas) {
      const d = new Date(v.t);
      for (const i of v.items) {
        const p = porId.get(i.id) || {};
        filas.push([d.toLocaleDateString("es-VE"), d.toLocaleTimeString("es-VE"), v.cajero, v.metodo, i.n, p.c || i.id, i.c, i.pr, Math.round(i.pr * i.c * 100) / 100, v.total, v.tasa || ""]);
      }
    }
    const csv = "﻿" + filas.map((f) => f.map((x) => `"${String(x == null ? "" : x).replace(/"/g, '""')}"`).join(";")).join("\n");
    descargar(csv, "ventas.csv", "text/csv");
  };
  $("#borrarVentas").onclick = () => {
    if (!confirm("¿Borrar todo el historial de ventas de este teléfono? Descarga el CSV antes si lo necesitas.")) return;
    ventas = []; LS.set("caja.ventas", ventas); pintarVentas();
  };
  function descargar(texto, nombre, tipo) {
    const a = document.createElement("a");
    a.href = URL.createObjectURL(new Blob([texto], { type: tipo }));
    a.download = nombre;
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href), 2000);
  }

  // ---------- Ajustes ----------
  function pintarAjustes() {
    $("#ajCajero").value = ajustes.cajero;
    $("#ajTasa").value = ajustes.tasa || "";
    $("#ajUmbral").value = ajustes.umbral;
    $("#ajUmbralTxt").textContent = Math.round(ajustes.umbral * 100) + "%";
    $("#ajCatalogo").checked = ajustes.catalogo;
    $("#ajSonido").checked = ajustes.sonido;
    pintarPrecios();
  }
  $("#ajCajero").oninput = (e) => { ajustes.cajero = e.target.value.trim(); guardarAjustes(); };
  $("#ajTasa").oninput = (e) => { ajustes.tasa = parseFloat(e.target.value) || 0; guardarAjustes(); pintarCarrito(); };
  $("#ajUmbral").oninput = (e) => { ajustes.umbral = +e.target.value; $("#ajUmbralTxt").textContent = Math.round(ajustes.umbral * 100) + "%"; guardarAjustes(); };
  $("#ajCatalogo").onchange = (e) => { ajustes.catalogo = e.target.checked; guardarAjustes(); };
  $("#ajSonido").onchange = (e) => { ajustes.sonido = e.target.checked; guardarAjustes(); };
  function pintarPrecios() {
    $("#preciosLista").innerHTML = Object.entries(precios).filter(([id]) => porId.has(id)).map(([id, v]) => {
      const p = porId.get(id);
      return `<li>${foto(p)}<span>${esc(p.n)}<br><small>${usd(v)}${p.pr != null ? " · catálogo " + usd(p.pr) : ""}</small></span><button data-id="${esc(id)}">Volver al del catálogo</button></li>`;
    }).join("") || `<li class="ayuda">Ninguno. Se cambian tocando “cambiar precio” en la cuenta.</li>`;
  }
  $("#preciosLista").addEventListener("click", (ev) => {
    const b = ev.target.closest("button[data-id]");
    if (!b) return;
    delete precios[b.dataset.id];
    LS.set("caja.precios", precios);
    pintarPrecios(); pintarCarrito();
  });

  // Compartir lo aprendido entre teléfonos
  const aB64 = (u8) => { let s = ""; for (let i = 0; i < u8.length; i++) s += String.fromCharCode(u8[i]); return btoa(s); };
  const deB64 = (s) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));
  $("#exportar").onclick = () => {
    const datos = {
      tipo: "caja-rapida", version: 1, fecha: new Date().toISOString(), precios,
      ejemplos: tienda.map((e) => ({ pid: e.pid, q: aB64(e.q), mini: e.mini, t: e.t })),
    };
    descargar(JSON.stringify(datos), "caja-aprendizaje-" + new Date().toISOString().slice(0, 10) + ".json", "application/json");
  };
  $("#importar").onchange = async (ev) => {
    const f = ev.target.files[0];
    ev.target.value = "";
    if (!f) return;
    try {
      const d = JSON.parse(await f.text());
      if (d.tipo !== "caja-rapida") throw new Error("archivo");
      const ya = new Set(tienda.map((e) => e.pid + aB64(e.q)));
      let n = 0;
      for (const e of d.ejemplos || []) {
        if (!porId.has(e.pid) || ya.has(e.pid + e.q)) continue;
        const q = deB64(e.q), x = { pid: e.pid, q, mini: e.mini || "", t: e.t || Date.now() };
        x.id = await DB.agregar(x);
        tienda.push({ ...x, v: Vision.deBytes(q) });
        n++;
      }
      Object.assign(precios, d.precios || {});
      LS.set("caja.precios", precios);
      pintarEnsenados(); pintarAjustes(); pintarCarrito();
      avisar(`Listo: ${n} fotos nuevas y ${Object.keys(d.precios || {}).length} precios cargados`);
    } catch (e) {
      avisar("Ese archivo no es de la caja rápida");
    }
  };

  // ---------- Pestañas ----------
  let tab = "cobrar";
  $("#tabs").addEventListener("click", (ev) => {
    const b = ev.target.closest("button[data-tab]");
    if (!b) return;
    tab = b.dataset.tab;
    document.querySelectorAll("#tabs button").forEach((x) => x.classList.toggle("on", x === b));
    for (const p of ["cobrar", "ensenar", "ventas", "ajustes"]) $("#p-" + p).hidden = p !== tab;
    const conCam = tab === "cobrar" || tab === "ensenar";
    $("#cam").hidden = !conCam;
    $("#cam").classList.toggle("ensenar", tab === "ensenar");
    $("#autoBtn").style.visibility = tab === "cobrar" ? "" : "hidden";
    $("#aviso").hidden = true;
    $("#totalBar").hidden = tab !== "cobrar";
    document.body.style.paddingBottom = tab === "cobrar" ? "" : "16px";
    if (tab === "ensenar") { pintarEnsenar(); pintarEnsenados(); }
    if (tab === "ventas") pintarVentas();
    if (tab === "ajustes") pintarAjustes();
    if (conCam && camLista) video.play().catch(() => {});
    mensajeCam();
    window.scrollTo(0, 0);
  });

  // ---------- Inicio ----------
  pintarCarrito();
  (async () => {
    abrirCamara();
    try {
      await DB.abrir();
      await Promise.all([Vision.cargar(""), cargarCatalogo(), cargarTienda()]);
      $("#disparo").disabled = false;
      $("#estado").textContent = `Reconocimiento listo (${tf.getBackend()}) · ${catVec.length} fotos del catálogo · ${tienda.length} fotos enseñadas · ${PRODS.length} productos`;
      mensajeCam();
      pintarEnsenados();
    } catch (e) {
      console.error(e);
      $("#camMsg").textContent = "No se pudo cargar el reconocimiento. Revisa la conexión y recarga.";
    }
  })();

  window.Caja = { reconocer, agregar, aprender, totales, get tienda() { return tienda; } }; // para pruebas
})();
