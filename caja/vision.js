// Reconocimiento de productos por imagen (sin código de barras).
// Usa MobileNet v2 (TensorFlow.js) para sacar una "huella" de 1280 números de cada foto.
// Dos fotos del mismo producto dan huellas parecidas; se comparan por similitud de coseno.
(function () {
  const NODO = "module_apply_default/MobilenetV2/Logits/AvgPool";
  const LADO = 224;
  let modelo = null;
  const lienzo = document.createElement("canvas");
  lienzo.width = lienzo.height = LADO;
  const ctx = lienzo.getContext("2d", { willReadFrequently: true });

  async function cargar(base) {
    if (modelo) return modelo;
    try { await tf.setBackend("webgl"); } catch (e) { /* usa el que haya */ }
    await tf.ready();
    modelo = await tf.loadGraphModel((base || "") + "modelo/model.json");
    // Primera pasada en vacío para que la siguiente sea rápida.
    tf.tidy(() => modelo.execute(tf.zeros([1, LADO, LADO, 3]), NODO));
    return modelo;
  }

  // Copia al lienzo de 224×224 el cuadrado central de la imagen (zoom = fracción del lado corto).
  function recortar(fuente, zoom) {
    const w = fuente.videoWidth || fuente.naturalWidth || fuente.width;
    const h = fuente.videoHeight || fuente.naturalHeight || fuente.height;
    const lado = Math.min(w, h) * (zoom || 1);
    ctx.fillStyle = "#fff";
    ctx.fillRect(0, 0, LADO, LADO);
    ctx.drawImage(fuente, (w - lado) / 2, (h - lado) / 2, lado, lado, 0, 0, LADO, LADO);
    return lienzo;
  }

  // Huella normalizada (largo 1) de una imagen, video o canvas.
  function huella(fuente, zoom) {
    const c = recortar(fuente, zoom);
    const datos = tf.tidy(() => {
      const x = tf.browser.fromPixels(c).toFloat().div(255).expandDims(0);
      const v = modelo.execute(x, NODO).reshape([-1]);
      return v.div(v.norm().add(1e-8));
    });
    const arr = datos.dataSync().slice();
    datos.dispose();
    return arr;
  }

  // Foto pequeña (JPEG) del recorte actual, para mostrar en la lista de fotos aprendidas.
  function miniatura(fuente, zoom, lado) {
    recortar(fuente, zoom);
    const m = document.createElement("canvas");
    m.width = m.height = lado || 96;
    m.getContext("2d").drawImage(lienzo, 0, 0, m.width, m.height);
    return m.toDataURL("image/jpeg", 0.7);
  }

  function similitud(a, b) {
    let s = 0;
    for (let i = 0; i < a.length; i++) s += a[i] * b[i];
    return s;
  }

  // Huellas como bytes (0-255) para guardarlas en poco espacio; al leerlas se vuelven a normalizar.
  function aBytes(v) {
    let max = 0;
    for (const x of v) if (x > max) max = x;
    const q = new Uint8Array(v.length);
    for (let i = 0; i < v.length; i++) q[i] = Math.max(0, Math.round((v[i] / (max || 1)) * 255));
    return q;
  }
  function deBytes(q) {
    const v = new Float32Array(q.length);
    let n = 0;
    for (let i = 0; i < q.length; i++) { v[i] = q[i]; n += q[i] * q[i]; }
    n = Math.sqrt(n) || 1;
    for (let i = 0; i < v.length; i++) v[i] /= n;
    return v;
  }

  window.Vision = { cargar, huella, miniatura, similitud, aBytes, deBytes, LADO };
})();
