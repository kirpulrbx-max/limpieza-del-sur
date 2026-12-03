(() => {
  const C = window.CONFIG, P = window.PRODUCTOS;
  const byId = Object.fromEntries(P.map(p => [p.id, p]));
  const $ = s => document.querySelector(s);
  const PAGE = 24;
  const ALL = "Todos";
  const state = { q: "", cat: ALL, sub: ALL };
  const KEY = window.PEDIDO_KEY || "lds-pedido";
  let cart = load();

  function load() { try { return JSON.parse(localStorage.getItem(KEY)) || []; } catch { return []; } }
  function save() { try { localStorage.setItem(KEY, JSON.stringify(cart)); } catch {} }
  const esc = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
  const norm = s => String(s).toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
  const money = n => `$${n.toFixed(2)}`;
  // el precio del catálogo es por la primera presentación (ej. "por paquete de 12 piezas")
  const lineTotal = l => { const p = byId[l.id]; return p.pr != null && l.unit === units(p)[0] ? p.pr * l.qty : null; };
  const units = p => p.u && p.u.length ? p.u : ["Unidad", "Docena", "Bulto"];
  P.forEach(p => { p._s = norm(`${p.n} ${p.c} ${p.sub || ""} ${p.cat}`); });

  // nombre corto e ícono de cada catálogo
  const CATS = {
    "Limpieza": ["Limpieza", "🧽"],
    "Navidad": ["Navidad", "🎄"],
    "Iluminación y pilas": ["Iluminación", "💡"],
    "Reflectores": ["Reflectores", "🔆"],
    "Recargables": ["Recargables", "🔋"],
    "Hogar, cocina y decoración": ["Hogar", "🏠"],
    "Repostería": ["Repostería", "🧁"],
    "Tecnología": ["Tecnología", "🎧"],
    "Electricidad": ["Electricidad", "⚡"],
    "Variedades, mascotas y juguetes": ["Variedades", "🧸"],
    "Ferretería, electricidad y plomería": ["Ferretería", "🔧"],
  };
  const short = c => (CATS[c] || [c])[0];

  // portada: la palabra grande y el color cambian con la sección
  const HERO = Object.assign({
    [ALL]: ["#5b78f8", "#3b5be0", "#8ea2ff", "#2f4fd6"],
    "Navidad": ["#d6303a", "#a3131f", "#ff8a7a", "#0f6b3a"],
    "Limpieza": ["#2563eb", "#1e3a8a", "#93c5fd", "#172554"],
    "Iluminación y pilas": ["#f59e0b", "#c2410c", "#fcd34d", "#9a3412"],
    "Reflectores": ["#4338ca", "#1e1b4b", "#a5b4fc", "#0f172a"],
    "Recargables": ["#16a34a", "#065f46", "#86efac", "#064e3b"],
    "Hogar, cocina y decoración": ["#0d9488", "#115e59", "#5eead4", "#134e4a"],
    "Repostería": ["#ec4899", "#9d174d", "#f9a8d4", "#831843"],
    "Tecnología": ["#334155", "#0f172a", "#94a3b8", "#020617"],
    "Electricidad": ["#eab308", "#a16207", "#fde047", "#713f12"],
    "Variedades, mascotas y juguetes": ["#f97316", "#c2410c", "#fdba74", "#7c2d12"],
    "Ferretería, electricidad y plomería": ["#64748b", "#334155", "#cbd5e1", "#1e293b"],
  }, window.HERO || {});
  const HERO_WORD = Object.assign({ [ALL]: "Catálogo" }, window.HERO_WORD || {});
  let heroNow = "";
  function fitHero() {
    const w = $("#heroWord"), box = $(".hero");
    w.style.fontSize = "100px";
    const max = innerWidth <= 760 ? box.clientHeight * .42 : box.clientHeight * .52;
    w.style.fontSize = Math.min(max, 100 * box.clientWidth * .9 / w.offsetWidth) + "px";
  }
  function renderHero() {
    const key = state.q ? "q" : state.cat;
    if (key === heroNow) return;
    const first = !heroNow; heroNow = key;
    const word = state.q ? "Búsqueda" : HERO_WORD[state.cat] || short(state.cat);
    const [a, b, c, d] = HERO[state.q ? ALL : state.cat] || HERO[ALL];
    $(".hero").style.background = `radial-gradient(circle at 20% 10%, ${c} 0, transparent 45%), radial-gradient(circle at 85% 80%, ${d} 0, transparent 55%), linear-gradient(135deg, ${a}, ${b})`;
    const w = $("#heroWord");
    const set = () => { w.textContent = word; fitHero(); w.classList.remove("swap"); };
    if (first) return set();
    w.classList.add("swap"); setTimeout(set, 220);
  }
  addEventListener("resize", fitHero);
  if (document.fonts) document.fonts.ready.then(fitHero);

  const shuffle = a => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.random() * (i + 1) | 0; [a[i], a[j]] = [a[j], a[i]]; } return a; };

  // ---- Secciones ----
  const order = Object.keys(CATS);
  const cats = [...new Set(P.map(p => p.cat))].sort((a, b) => (order.indexOf(a) + 1 || 99) - (order.indexOf(b) + 1 || 99));
  const icon = c => c === ALL ? "🛍️" : (CATS[c] || [, "•"])[1];
  const label = c => c === ALL ? "Todos los productos" : short(c);
  const count = c => c === ALL ? P.length : P.filter(p => p.cat === c).length;
  const subsOf = c => c === ALL ? [] : [...new Set(P.filter(p => p.cat === c && p.sub).map(p => p.sub))];

  function renderTree() {
    const item = (c, subs) => {
      const open = subs.length && state.cat === c;
      return `<li class="${open ? "open" : ""}">
        <button class="${state.cat === c && state.sub === ALL && !state.q ? "on" : ""}" data-cat="${esc(c)}"><span class="ico">${icon(c)}</span>${esc(label(c))}<span class="n">${count(c)}</span>${subs.length ? `<span class="chev">▾</span>` : ""}</button>
        ${subs.length ? `<ul>${subs.map(s => `<li><button class="${state.cat === c && state.sub === s ? "on" : ""}" data-cat="${esc(c)}" data-sub="${esc(s)}">${esc(s)}</button></li>`).join("")}</ul>` : ""}
      </li>`;
    };
    $("#tree").innerHTML = item(ALL, []) + cats.map(c => item(c, subsOf(c))).join("");
  }
  const tiles = () => [ALL, ...cats].map(c => `<button class="tile ${state.cat === c && !state.q ? "on" : ""}" data-go="${esc(c)}">
      <span class="ico">${icon(c)}</span><span><b>${esc(label(c))}</b><small>${count(c)} producto${count(c) === 1 ? "" : "s"}</small></span></button>`).join("");

  function renderNav() {
    renderTree(); renderHero();
    // barra fija del celular: sección actual + subsecciones
    $("#secIco").textContent = state.q ? "🔍" : icon(state.cat);
    $("#secName").textContent = state.q ? `“${state.q}”` : label(state.cat);
    const subs = state.q ? [] : subsOf(state.cat);
    const sc = $("#subchips");
    sc.innerHTML = subs.length ? [ALL, ...subs].map(s => `<button class="chip ${state.sub === s ? "on" : ""}" data-sub="${esc(s)}">${esc(s === ALL ? "Todo" : s)}</button>`).join("") : "";
    const on = sc.querySelector(".on");
    if (on) sc.scrollLeft = on.offsetLeft - sc.clientWidth / 2 + on.offsetWidth / 2;
    $("#tiles").innerHTML = tiles();
    $("#homeTiles").hidden = state.cat !== ALL || !!state.q;
    $("#homeTilesGrid").innerHTML = cats.map(c => `<button class="tile" data-go="${esc(c)}"><span class="ico">${icon(c)}</span><span><b>${esc(short(c))}</b><small>${count(c)} producto${count(c) === 1 ? "" : "s"}</small></span></button>`).join("");
    // título de la sección
    $("#secTitle").innerHTML = state.q ? `Resultados para “${esc(state.q)}”`
      : `<span>${icon(state.cat)}</span> ${esc(label(state.cat))}${state.sub !== ALL ? ` <i>›</i> ${esc(state.sub)}` : ""}`;
    $("#clearFilter").hidden = state.cat === ALL && !state.q;
  }

  // ---- Dirección (para que el botón Atrás del teléfono vuelva a la sección anterior) ----
  function syncUrl(push) {
    const u = new URLSearchParams();
    if (state.cat !== ALL) u.set("s", short(state.cat));
    if (state.sub !== ALL) u.set("sub", state.sub);
    if (state.q) u.set("q", state.q);
    const url = location.pathname + (u.toString() ? `?${u}` : "") + location.hash;
    try { history[push ? "pushState" : "replaceState"](null, "", url); } catch {}
  }
  function readUrl() {
    const u = new URLSearchParams(location.search);
    const cat = cats.find(c => short(c) === u.get("s") || c === u.get("s")) || ALL;
    state.cat = cat;
    state.sub = subsOf(cat).includes(u.get("sub")) ? u.get("sub") : ALL;
    state.q = u.get("q") || "";
    $("#q").value = $("#mq").value = state.q;
  }
  addEventListener("popstate", () => { readUrl(); renderNav(); renderGrid(); });

  const stickH = () => { const b = $("#mbar"); return b.offsetParent ? b.offsetHeight : 0; };
  // lleva al comienzo de la lista si la persona ya bajó
  function toResults(force) {
    const top = $("#results").getBoundingClientRect().top + scrollY - stickH() - 12;
    if (force || scrollY > top) scrollTo({ top, behavior: "smooth" });
  }

  function go(cat, sub = ALL) {
    state.cat = cat; state.sub = sub; state.q = ""; $("#q").value = $("#mq").value = "";
    syncUrl(true); closeSheet(); renderNav(); renderGrid(); toResults();
  }
  document.addEventListener("click", e => {
    const g = e.target.closest("[data-go]");
    if (g) { e.preventDefault(); return go(g.dataset.go, g.dataset.gosub || ALL); }
    if (e.target.closest("[data-sections]")) return openSheet();
  });
  $("#tree").addEventListener("click", e => {
    const b = e.target.closest("[data-cat]"); if (b) go(b.dataset.cat, b.dataset.sub || ALL);
  });
  $("#subchips").addEventListener("click", e => {
    const b = e.target.closest("[data-sub]"); if (b) go(state.cat, b.dataset.sub);
  });
  $("#clearFilter").addEventListener("click", () => go(ALL));

  // ---- Búsqueda (busca en todo el catálogo) ----
  let t;
  function setQuery(v, now) {
    clearTimeout(t);
    t = setTimeout(() => {
      v = v.trim();
      if (v === state.q) return;
      if (!state.q && v) syncUrl(true); // guarda la sección donde estaba antes de buscar
      state.q = v; if (v) { state.cat = ALL; state.sub = ALL; }
      $("#q").value = $("#mq").value = v;
      syncUrl(false); renderNav(); renderGrid();
    }, now ? 0 : 250);
  }
  $("#q").addEventListener("input", e => setQuery(e.target.value));
  $("#mq").addEventListener("input", e => setQuery(e.target.value));
  $("#searchForm").addEventListener("submit", e => { e.preventDefault(); setQuery($("#q").value, true); setTimeout(() => toResults(true), 30); $("#q").blur(); });
  $("#mSearchForm").addEventListener("submit", e => { e.preventDefault(); setQuery($("#mq").value, true); setTimeout(() => toResults(), 30); $("#mq").blur(); });
  $("#focusSearch").addEventListener("click", () => { $("#catalogo").scrollIntoView({ behavior: "smooth" }); setTimeout(() => $("#q").focus(), 350); });
  $("#mSearch").addEventListener("click", () => {
    const f = $("#mSearchForm"); f.hidden = !f.hidden;
    if (!f.hidden) $("#mq").focus();
  });
  $("#brand").addEventListener("click", () => go(ALL));

  function filtered() {
    const words = norm(state.q).split(/\s+/).filter(Boolean);
    return P.filter(p =>
      (state.cat === ALL || p.cat === state.cat) &&
      (state.sub === ALL || p.sub === state.sub) &&
      words.every(w => p._s.includes(w)))
      // primero los productos con precio; los que no tienen precio van al final (sort es estable)
      .sort((a, b) => (a.pr == null) - (b.pr == null));
  }

  // ---- Selector de secciones (ventana) ----
  function openSheet() { $("#tiles").innerHTML = tiles(); $("#sheet").hidden = false; document.body.style.overflow = "hidden"; }
  function closeSheet() { if ($("#sheet").hidden) return; $("#sheet").hidden = true; document.body.style.overflow = ""; }
  $("#secBtn").addEventListener("click", openSheet);
  $("#closeSheet").addEventListener("click", closeSheet);
  $("#sheet").addEventListener("click", e => { if (e.target === $("#sheet")) closeSheet(); });

  // ---- Tarjetas ----
  function card(p) {
    const sub = [p.pr != null && p.c ? `Cód: ${p.c}` : "", p.p || (p.b ? `Bulto: ${p.b}` : "")].filter(Boolean).join(" · ");
    return `<article class="card" data-id="${p.id}">
      <button class="ph" data-zoom aria-label="Ver foto de ${esc(p.n)}">
        <img src="${p.img}" alt="${esc(p.n)}" loading="lazy" decoding="async">
        <span class="tag">${esc(p.sub || short(p.cat))}</span>
      </button>
      <div class="info">
        <h3>${esc(p.n)}</h3>
        ${p.pr != null ? `<span class="price">${money(p.pr)}</span>` : p.c ? `<span class="code">${esc(p.c)}</span>` : ""}
      </div>
      <div class="sub">${sub ? `<span class="dot">●</span> ${esc(sub)}` : ""}</div>
      <div class="acts">
        <button class="btn ghost sm" data-add>Agregar</button>
        <button class="btn dark sm" data-buy>Pedir ya</button>
      </div>
    </article>`;
  }

  // ---- Lista infinita: va cargando productos al bajar hasta que se acaba la sección ----
  let list = [], shown = 0;
  function renderGrid() {
    list = filtered(); shown = 0;
    $("#grid").innerHTML = "";
    $("#resultCount").textContent = list.length ? `${list.length} producto${list.length === 1 ? "" : "s"}` : "";
    $("#empty").hidden = list.length > 0;
    $("#emptyQ").textContent = state.q ? `“${state.q}”` : "productos";
    more();
  }
  // siguiente sección para seguir viendo al terminar
  function nextSection() {
    if (state.q || state.cat === ALL) return null;
    const subs = subsOf(state.cat);
    if (state.sub !== ALL) {
      const i = subs.indexOf(state.sub);
      if (i < subs.length - 1) return [state.cat, subs[i + 1], subs[i + 1]];
    }
    const c = cats[(cats.indexOf(state.cat) + 1) % cats.length];
    return [c, ALL, short(c)];
  }
  function more() {
    const next = list.slice(shown, shown + PAGE);
    $("#grid").insertAdjacentHTML("beforeend", next.map(card).join(""));
    shown += next.length;
    const m = $("#more");
    if (shown < list.length) {
      m.className = "more";
      m.innerHTML = `<span class="loading"><i></i>Cargando más productos… (${shown} de ${list.length})</span>
        <button class="btn ghost" data-more>Ver más productos</button>`;
      requestAnimationFrame(check);
      return;
    }
    if (!list.length) { m.className = "more"; m.innerHTML = ""; return; }
    m.className = "more end";
    const where = state.q ? "de esta búsqueda" : state.sub !== ALL ? `de ${state.sub}` : state.cat === ALL ? "del catálogo" : `de ${short(state.cat)}`;
    const nx = nextSection();
    m.innerHTML = `<p><b>✓ Ya viste ${list.length === 1 ? "el único producto" : `los ${list.length} productos`} ${esc(where)}</b></p>
      <div class="end-acts">
        ${nx ? `<button class="btn dark" data-go="${esc(nx[0])}" data-gosub="${esc(nx[1])}">Seguir con ${esc(nx[2])} →</button>` : ""}
        <button class="btn ghost" data-sections>Ver todas las secciones</button>
      </div>`;
  }
  function check() {
    if (shown < list.length && $("#more").getBoundingClientRect().top < innerHeight + 900) more();
  }
  if ("IntersectionObserver" in window) new IntersectionObserver(e => { if (e[0].isIntersecting) check(); }, { rootMargin: "900px 0px" }).observe($("#more"));
  addEventListener("scroll", check, { passive: true });
  $("#more").addEventListener("click", e => { if (e.target.closest("[data-more]")) more(); });

  // ---- Recomendados ----
  $("#rail").innerHTML = shuffle(P.filter(p => p.pr != null)).slice(0, 12).map(card).join("");
  const step = () => $("#rail").firstElementChild.offsetWidth + 18;
  $("#recPrev").addEventListener("click", () => $("#rail").scrollBy({ left: -step(), behavior: "smooth" }));
  $("#recNext").addEventListener("click", () => $("#rail").scrollBy({ left: step(), behavior: "smooth" }));

  function onCard(e) {
    const el = e.target.closest(".card"); if (!el) return;
    const p = byId[el.dataset.id];
    if (e.target.closest("[data-zoom]")) return openZoom(p);
    const add = e.target.closest("[data-add]");
    if (add) {
      addToCart(p.id, units(p)[0], 1);
      add.textContent = "✓ Agregado"; add.classList.add("ok");
      setTimeout(() => { add.textContent = "Agregar"; add.classList.remove("ok"); }, 1200);
    }
    if (e.target.closest("[data-buy]")) { addToCart(p.id, units(p)[0], 1); openCart(); }
  }
  $("#grid").addEventListener("click", onCard);
  $("#rail").addEventListener("click", onCard);

  // ---- Carrito ----
  function addToCart(id, unit, qty) {
    const l = cart.find(x => x.id === id && x.unit === unit);
    if (l) l.qty += qty; else cart.push({ id, unit, qty });
    save(); renderCart();
    const b = $("#openCart"); b.classList.remove("bump"); void b.offsetWidth; b.classList.add("bump");
    toast(`${byId[id].n} agregado al pedido`);
  }
  function renderCart() {
    cart = cart.filter(l => byId[l.id]);
    const n = cart.reduce((s, l) => s + l.qty, 0);
    $("#cartCount").textContent = $("#mCount").textContent = $("#fabCount").textContent = n;
    $("#emptyCart").hidden = cart.length > 0;
    $("#orderForm").hidden = cart.length === 0;
    $("#lines").innerHTML = cart.map((l, i) => {
      const p = byId[l.id], t = lineTotal(l);
      const meta = [p.c ? `Cód: ${esc(p.c)}` : "", p.pr != null ? `${money(p.pr)} ${esc((p.p || "c/u").toLowerCase())}` : ""].filter(Boolean).join(" · ");
      return `<li class="line" data-i="${i}">
        <img src="${p.img}" alt="">
        <div><b>${esc(p.n)}</b>${meta ? `<span class="meta">${meta}</span>` : ""}
          <div class="ctl">
            <div class="qty"><button type="button" data-cstep="-1" aria-label="Menos">−</button><input type="number" min="1" value="${l.qty}" data-cqty aria-label="Cantidad"><button type="button" data-cstep="1" aria-label="Más">+</button></div>
            <select class="unit" data-cunit aria-label="Presentación">${units(p).map(u => `<option ${u === l.unit ? "selected" : ""}>${esc(u)}</option>`).join("")}</select>
          </div>
          ${t != null ? `<span class="sub-total">${money(t)}</span>` : p.pr != null ? `<span class="meta">Precio por ${esc(l.unit.toLowerCase())}: a confirmar</span>` : ""}
        </div>
        <button class="rm" data-rm aria-label="Quitar">×</button>
      </li>`;
    }).join("");
    const priced = cart.map(lineTotal).filter(t => t != null);
    $("#total").hidden = !priced.length;
    $("#total").innerHTML = `<span>Total estimado</span><b>${money(priced.reduce((a, b) => a + b, 0))}</b>${priced.length < cart.length ? "<small>Algunos productos no tienen precio; el vendedor te lo confirma.</small>" : ""}`;
    floaters();
  }
  $("#lines").addEventListener("click", e => {
    const li = e.target.closest(".line"); if (!li) return;
    const l = cart[+li.dataset.i];
    if (e.target.closest("[data-rm]")) cart.splice(+li.dataset.i, 1);
    else if (e.target.closest("[data-cstep]")) l.qty = Math.max(1, l.qty + +e.target.closest("[data-cstep]").dataset.cstep);
    else return;
    save(); renderCart();
  });
  $("#lines").addEventListener("change", e => {
    const li = e.target.closest(".line"); if (!li) return;
    const l = cart[+li.dataset.i];
    if (e.target.matches("[data-cqty]")) l.qty = Math.max(1, parseInt(e.target.value) || 1);
    if (e.target.matches("[data-cunit]")) l.unit = e.target.value;
    save(); renderCart();
  });
  $("#clearCart").addEventListener("click", () => { if (confirm("¿Vaciar todo el pedido?")) { cart = []; save(); renderCart(); } });

  const drawer = $("#drawer"), scrim = $("#scrim");
  function openCart() { drawer.classList.add("open"); drawer.setAttribute("aria-hidden", "false"); scrim.hidden = false; document.body.style.overflow = "hidden"; }
  function closeCart() { drawer.classList.remove("open"); drawer.setAttribute("aria-hidden", "true"); scrim.hidden = true; document.body.style.overflow = ""; }
  $("#openCart").addEventListener("click", openCart);
  $("#closeCart").addEventListener("click", closeCart);
  scrim.addEventListener("click", closeCart);

  // ---- Formulario y WhatsApp ----
  const radios = (el, name, items) => {
    $(el).innerHTML = items.map((it, i) => {
      const o = typeof it === "string" ? { nombre: it } : it;
      return `<label class="opt"><input type="radio" name="${name}" value="${i}" ${i === 0 ? "checked" : ""}><span>${esc(o.nombre)}${o.detalle ? `<small>${esc(o.detalle)}</small>` : ""}</span></label>`;
    }).join("");
  };
  radios("#vendedores", "vendedor", C.vendedores);
  if (C.vendedores.length === 1) $("#vendedores").previousElementSibling.hidden = $("#vendedores").hidden = true;

  const FORM_KEY = "lds-cliente";
  const form = $("#orderForm");
  try { const d = JSON.parse(localStorage.getItem(FORM_KEY)) || {}; for (const k of ["nombre", "doc", "tel", "dir"]) if (d[k]) form.elements[k].value = d[k]; } catch {}

  form.addEventListener("submit", e => {
    e.preventDefault();
    const f = form.elements, err = $("#err");
    const vend = form.querySelector("[name=vendedor]:checked");
    const missing = [];
    if (!f.nombre.value.trim()) missing.push("tu nombre");
    if (!f.tel.value.trim()) missing.push("tu teléfono");
    if (!vend) missing.push("el vendedor");
    if (missing.length) { err.textContent = `Falta: ${missing.join(", ")}.`; err.hidden = false; return; }
    err.hidden = true;
    try { localStorage.setItem(FORM_KEY, JSON.stringify({ nombre: f.nombre.value, doc: f.doc.value, tel: f.tel.value, dir: f.dir.value })); } catch {}

    const v = C.vendedores[+vend.value];
    const items = cart.map((l, i) => {
      const p = byId[l.id], t = lineTotal(l);
      return `${i + 1}. ${p.n}${p.c ? `\n    Cód: ${p.c}` : ""}\n    Cant: ${l.qty} ${l.unit}${t != null ? ` — ${money(t)}` : ""}`;
    });
    const priced = cart.map(lineTotal).filter(t => t != null);
    const msg = [
      `*NUEVO PEDIDO — ${C.empresa}*`,
      ``,
      `*Cliente:* ${f.nombre.value.trim()}`,
      f.doc.value.trim() ? `*Cédula/RIF:* ${f.doc.value.trim()}` : null,
      `*Teléfono:* ${f.tel.value.trim()}`,
      f.dir.value.trim() ? `*Dirección:* ${f.dir.value.trim()}` : null,
      ``,
      `*Productos (${cart.length}):*`,
      ...items,
      priced.length ? `\n*Total estimado:* ${money(priced.reduce((a, b) => a + b, 0))}${priced.length < cart.length ? " (sin los productos sin precio)" : ""}` : null,
      f.notas.value.trim() ? `\n*Notas:* ${f.notas.value.trim()}` : null,
      ``,
      `Por favor confirmar disponibilidad y precio. ¡Gracias!`,
    ].filter(x => x !== null).join("\n");
    window.open(`https://wa.me/${v.whatsapp.replace(/\D/g, "")}?text=${encodeURIComponent(msg)}`, "_blank", "noopener");
    toast(`Abriendo WhatsApp de ${v.nombre}…`);
  });

  // ---- Zoom y aviso ----
  function openZoom(p) {
    $("#zoomImg").src = p.img; $("#zoomImg").alt = p.n;
    $("#zoomCap").textContent = p.c ? `${p.n} — Cód: ${p.c}` : p.n;
    $("#zoom").hidden = false;
  }
  $("#zoom").addEventListener("click", () => { $("#zoom").hidden = true; });
  document.addEventListener("keydown", e => { if (e.key === "Escape") { $("#zoom").hidden = true; closeCart(); closeSheet(); } });
  let tt;
  function toast(s) { const el = $("#toast"); el.textContent = s; el.classList.add("show"); clearTimeout(tt); tt = setTimeout(() => el.classList.remove("show"), 1800); }

  // ---- Pie ----
  $("#ctaCart").addEventListener("click", openCart);
  $("#footName").textContent = C.empresa;
  $("#footRif").textContent = `RIF ${C.rif}`;
  $("#footCats").innerHTML = cats.map(c => `<li><a href="#catalogo" data-go="${esc(c)}">${esc(short(c))}</a></li>`).join("");
  $("#footVend").innerHTML = C.vendedores.map(v => `<li><a href="https://wa.me/${v.whatsapp.replace(/\D/g, "")}" target="_blank" rel="noopener">${esc(v.nombre)}</a></li>`).join("");
  $("#copy").textContent = `© ${new Date().getFullYear()} ${C.empresa}`;

  // ---- Botones flotantes: volver arriba y ver pedido ----
  function floaters() {
    const y = scrollY, top = $("#results").getBoundingClientRect().top + y;
    $("#toTop").classList.toggle("show", y > top + 900);
    $("#fabCart").classList.toggle("show", cart.length > 0 && y > top);
  }
  addEventListener("scroll", floaters, { passive: true });
  $("#toTop").addEventListener("click", () => toResults(true));
  $("#fabCart").addEventListener("click", openCart);
  $("#mCart").addEventListener("click", openCart);

  // ---- Ventana emergente de promoción (una vez por visita) ----
  const promo = C.promo;
  if (promo && cats.includes(promo.seccion) && $("#promo")) {
    let seen = false;
    try { seen = sessionStorage.getItem("lds-promo") === promo.img; } catch {}
    if (!seen) setTimeout(() => {
      $("#promoImg").src = (window.PROMO_BASE || "") + promo.img;
      $("#promoImg").alt = promo.texto || "";
      $("#promo").hidden = false; document.body.style.overflow = "hidden";
      try { sessionStorage.setItem("lds-promo", promo.img); } catch {}
    }, 900);
    const closePromo = () => { $("#promo").hidden = true; document.body.style.overflow = ""; };
    $("#promo").addEventListener("click", e => {
      if (e.target.closest("[data-promo-go]")) { closePromo(); go(promo.seccion); toResults(true); }
      else if (e.target.closest("#closePromo") || e.target === $("#promo")) closePromo();
    });
    document.addEventListener("keydown", e => { if (e.key === "Escape" && !$("#promo").hidden) closePromo(); });
  }

  readUrl(); renderNav(); renderGrid(); renderCart();
})();
