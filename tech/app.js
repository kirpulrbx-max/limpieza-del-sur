(() => {
  const C = window.CONFIG, P = window.PRODUCTOS;
  const $ = s => document.querySelector(s);
  const esc = s => String(s ?? "").replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);
  const money = n => C.moneda + (Math.round(n * 100) / 100).toFixed(2).replace(/\.00$/, "");
  const norm = s => String(s || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");
  const byId = Object.fromEntries(P.map(p => [p.id, p]));

  const ICONS = {
    "Cargadores": "🔌", "Cables": "🔗", "Forros": "📱", "Protectores de pantalla": "🛡️", "Audífonos": "🎧",
    "Power banks": "🔋", "Más tech": "⌚", "Luces": "💡", "Interior": "🎛️", "Exterior": "🏎️", "Rines": "🛞",
  };
  const icon = p => ICONS[p.sub] || (p.m === "auto" ? "🏁" : "📱");
  const WORLD = { todo: "Todos los productos", tech: "Tech", auto: "Tuning" };

  // ---------- Textos de la tienda ----------
  document.title = `${C.nombre} — Accesorios tech y tuning`;
  $("#brandName").textContent = C.nombre;
  $("#lema").textContent = C.lema;
  $("#footName").textContent = C.nombre;
  const info = [C.ciudad, C.instagram && `<a href="https://instagram.com/${esc(C.instagram)}" target="_blank" rel="noopener">@${esc(C.instagram)}</a>`, waOk() && `<a href="https://wa.me/${waNum()}" target="_blank" rel="noopener">WhatsApp</a>`].filter(Boolean);
  $("#footInfo").innerHTML = info.join(" · ");
  $("#copy").textContent = `© ${new Date().getFullYear()} ${C.nombre}. Precios y disponibilidad se confirman por WhatsApp.`;
  function waNum() { return String(C.whatsapp || "").replace(/\D/g, ""); }
  function waOk() { return waNum().length >= 10; }

  // ---------- Filtros ----------
  const st = { world: "todo", sub: "", q: "" };
  function setWorld(w, scroll) {
    st.world = w; st.sub = "";
    document.body.classList.toggle("w-auto", w === "auto");
    document.querySelectorAll(".tabs button").forEach(b => b.classList.toggle("on", b.dataset.world === w));
    render();
    if (scroll) $("#tienda").scrollIntoView({ behavior: "smooth" });
  }
  document.querySelectorAll("[data-world]").forEach(b => b.addEventListener("click", () => setWorld(b.dataset.world, !!b.closest(".worlds"))));
  $("#q").addEventListener("input", e => { st.q = e.target.value; render(); });
  $("#chips").addEventListener("click", e => {
    const b = e.target.closest("button"); if (!b) return;
    st.sub = st.sub === b.dataset.sub ? "" : b.dataset.sub; render();
  });

  function card(p) {
    const art = p.img ? `<img src="${esc(p.img)}" alt="" loading="lazy">` : icon(p);
    const price = p.pr != null ? `<span class="price">${money(p.pr)}</span>` : `<span class="price ask">Consultar precio</span>`;
    return `<article class="card ${p.m}">
      <button class="art ${p.m}" data-open="${p.id}" aria-label="Ver ${esc(p.n)}">${art}<span class="tag">${esc(p.sub)}</span></button>
      <div class="card-body">
        <h3>${esc(p.n)}</h3>
        ${p.d ? `<p>${esc(p.d)}</p>` : ""}
        <div class="card-foot">${price}<button class="add" data-add="${p.id}" aria-label="Agregar ${esc(p.n)}">+</button></div>
      </div>
    </article>`;
  }

  function render() {
    const inWorld = P.filter(p => st.world === "todo" || p.m === st.world);
    const subs = [...new Set(inWorld.map(p => p.sub))];
    $("#chips").innerHTML = subs.map(s => `<button data-sub="${esc(s)}" class="${s === st.sub ? "on" : ""}">${ICONS[s] || ""} ${esc(s)}</button>`).join("");
    const q = norm(st.q).trim().split(/\s+/).filter(Boolean);
    const list = inWorld.filter(p => (!st.sub || p.sub === st.sub) && q.every(w => norm(`${p.n} ${p.sub} ${p.d} ${p.id}`).includes(w)));
    $("#grid").innerHTML = list.map(card).join("");
    $("#empty").hidden = list.length > 0;
    $("#gridTitle").textContent = (st.sub || WORLD[st.world]) + ` · ${list.length}`;
    const tops = inWorld.filter(p => p.top);
    $("#topBlock").hidden = !tops.length || !!st.q || !!st.sub;
    $("#rail").innerHTML = tops.map(card).join("");
  }

  document.addEventListener("click", e => {
    const o = e.target.closest("[data-open]"); if (o) return openModal(o.dataset.open);
    const a = e.target.closest("[data-add]"); if (a) {
      const p = byId[a.dataset.add];
      if (p.op || p.pide) openModal(p.id); else addToCart(p, {}, 1);
    }
  });

  // ---------- Detalle del producto ----------
  let cur = null;
  function openModal(id) {
    cur = byId[id]; const p = cur;
    $("#mArt").className = "m-art " + p.m;
    $("#mArt").innerHTML = p.img ? `<img src="${esc(p.img)}" alt="">` : icon(p);
    $("#mSub").textContent = (p.m === "auto" ? "Tuning · " : "Tech · ") + p.sub;
    $("#mName").textContent = p.n;
    $("#mDesc").textContent = p.d || "";
    $("#mPrice").className = "price" + (p.pr != null ? "" : " ask");
    $("#mPrice").textContent = p.pr != null ? money(p.pr) : "Precio a consultar — te lo confirmamos por WhatsApp";
    let h = "";
    for (const [k, vals] of Object.entries(p.op || {})) {
      h += `<div class="field">${esc(k)}<div class="opts">${vals.map((v, i) => `<label><input type="radio" name="op:${esc(k)}" value="${esc(v)}" ${i ? "" : "checked"}><span>${esc(v)}</span></label>`).join("")}</div></div>`;
    }
    if (p.pide) h += `<label class="field">${esc(p.pide)} *<input type="text" name="pide" required placeholder="Escríbelo aquí"></label>`;
    $("#mOpts").innerHTML = h;
    $("#mQty").value = 1;
    $("#modal").hidden = false;
    document.body.style.overflow = "hidden";
  }
  function closeModal() { $("#modal").hidden = true; document.body.style.overflow = ""; }
  $("#closeModal").onclick = closeModal;
  $("#modal").addEventListener("click", e => { if (e.target.id === "modal") closeModal(); });
  document.querySelectorAll("[data-q]").forEach(b => b.onclick = () => { $("#mQty").value = Math.max(1, (+$("#mQty").value || 1) + +b.dataset.q); });
  $("#mForm").addEventListener("submit", e => {
    e.preventDefault();
    const f = e.target, sel = {};
    for (const k of Object.keys(cur.op || {})) sel[k] = f.querySelector(`[name="op:${CSS.escape(k)}"]:checked`)?.value;
    if (cur.pide) {
      const v = f.elements.pide.value.trim();
      if (!v) { f.elements.pide.focus(); f.elements.pide.placeholder = "Falta este dato"; return; }
      sel[cur.pide] = v;
    }
    addToCart(cur, sel, Math.max(1, +$("#mQty").value || 1));
    closeModal();
  });

  // ---------- Pedido ----------
  const KEY = "tt_pedido";
  let cart = (() => { try { return JSON.parse(localStorage.getItem(KEY)) || []; } catch { return []; } })().filter(l => byId[l.id]);
  const save = () => { try { localStorage.setItem(KEY, JSON.stringify(cart)); } catch {} };
  const selTxt = sel => Object.entries(sel || {}).map(([k, v]) => `${k}: ${v}`).join(" · ");

  function addToCart(p, sel, qty) {
    const key = p.id + "|" + JSON.stringify(sel);
    const l = cart.find(x => x.key === key);
    if (l) l.qty += qty; else cart.push({ key, id: p.id, sel, qty });
    save(); drawCart();
    toast(`✓ ${p.n} agregado`);
    const b = $("#openCart"); b.classList.remove("bump"); void b.offsetWidth; b.classList.add("bump");
  }

  function drawCart() {
    const n = cart.reduce((s, l) => s + l.qty, 0);
    $("#cartCount").textContent = n;
    $("#emptyCart").hidden = cart.length > 0;
    $("#orderForm").hidden = cart.length === 0;
    $("#lines").innerHTML = cart.map((l, i) => {
      const p = byId[l.id];
      return `<li>
        <div class="l-art">${p.img ? `<img src="${esc(p.img)}" alt="">` : icon(p)}</div>
        <div class="l-info"><b>${esc(p.n)}</b>${l.sel && Object.keys(l.sel).length ? `<small>${esc(selTxt(l.sel))}</small>` : ""}<small>${p.pr != null ? money(p.pr * l.qty) : "Precio a consultar"}</small></div>
        <div class="l-ctrl"><div class="qty"><button data-l="${i}" data-d="-1" aria-label="Menos">−</button><span>${l.qty}</span><button data-l="${i}" data-d="1" aria-label="Más">+</button></div><button class="rm" data-rm="${i}">Quitar</button></div>
      </li>`;
    }).join("");
    const priced = cart.filter(l => byId[l.id].pr != null);
    const sum = priced.reduce((s, l) => s + byId[l.id].pr * l.qty, 0);
    $("#total").hidden = !priced.length;
    $("#total").innerHTML = `<span>Total estimado${priced.length < cart.length ? "<small>Sin los productos a consultar</small>" : ""}</span><span>${money(sum)}</span>`;
  }
  $("#lines").addEventListener("click", e => {
    const d = e.target.closest("[data-d]"), r = e.target.closest("[data-rm]");
    if (d) { const l = cart[+d.dataset.l]; l.qty += +d.dataset.d; if (l.qty < 1) cart.splice(+d.dataset.l, 1); }
    else if (r) cart.splice(+r.dataset.rm, 1);
    else return;
    save(); drawCart();
  });
  $("#clearCart").onclick = () => { if (confirm("¿Vaciar el pedido?")) { cart = []; save(); drawCart(); } };

  function openCart(o) {
    $("#drawer").classList.toggle("open", o); $("#drawer").setAttribute("aria-hidden", !o);
    $("#scrim").hidden = !o; document.body.style.overflow = o ? "hidden" : "";
  }
  $("#openCart").onclick = () => openCart(true);
  $("#closeCart").onclick = $("#scrim").onclick = () => openCart(false);
  document.addEventListener("keydown", e => { if (e.key === "Escape") { closeModal(); openCart(false); } });

  $("#entregas").innerHTML = C.entregas.map((v, i) => `<label><input type="radio" name="entrega" value="${esc(v)}" ${i ? "" : "checked"}><span>${esc(v)}</span></label>`).join("");

  const form = $("#orderForm"), FORM_KEY = "tt_datos";
  try { const d = JSON.parse(localStorage.getItem(FORM_KEY)) || {}; for (const k of ["nombre", "tel", "dir"]) if (d[k]) form.elements[k].value = d[k]; } catch {}
  form.addEventListener("submit", e => {
    e.preventDefault();
    const f = form.elements, err = $("#err");
    err.hidden = true;
    if (!f.nombre.value.trim() || !f.tel.value.trim()) { err.textContent = "Escribe tu nombre y teléfono."; err.hidden = false; return; }
    if (!waOk()) { err.textContent = "La tienda aún no tiene número de WhatsApp configurado (config.js)."; err.hidden = false; return; }
    try { localStorage.setItem(FORM_KEY, JSON.stringify({ nombre: f.nombre.value, tel: f.tel.value, dir: f.dir.value })); } catch {}
    const rows = cart.map(l => {
      const p = byId[l.id], extra = selTxt(l.sel);
      return `• ${l.qty} × ${p.n}${extra ? ` (${extra})` : ""}${p.pr != null ? ` — ${money(p.pr * l.qty)}` : ""}`;
    });
    const priced = cart.filter(l => byId[l.id].pr != null);
    const sum = priced.reduce((s, l) => s + byId[l.id].pr * l.qty, 0);
    const msg = [
      `¡Hola ${C.nombre}! Quiero hacer este pedido:`, "", ...rows, "",
      priced.length ? `Total estimado: ${money(sum)}${priced.length < cart.length ? " (sin los productos a consultar)" : ""}` : "",
      `Nombre: ${f.nombre.value.trim()}`, `Teléfono: ${f.tel.value.trim()}`,
      f.dir.value.trim() && `Dirección: ${f.dir.value.trim()}`,
      `Entrega: ${form.querySelector("[name=entrega]:checked")?.value || ""}`,
      f.notas.value.trim() && `Notas: ${f.notas.value.trim()}`,
    ].filter(x => x !== false).join("\n").replace(/\n{3,}/g, "\n\n");
    window.open(`https://wa.me/${waNum()}?text=${encodeURIComponent(msg)}`, "_blank", "noopener");
  });

  let tt;
  function toast(t) { const el = $("#toast"); el.textContent = t; el.hidden = false; clearTimeout(tt); tt = setTimeout(() => el.hidden = true, 1800); }

  render(); drawCart();
})();
