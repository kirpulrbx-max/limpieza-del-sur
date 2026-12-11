# Tienda Tech & Tuning

Página estática (HTML + CSS + JS). Se abre con `index.html` o se sube tal cual a Netlify, GitHub Pages o Vercel.

## Qué editar
- `config.js` — nombre de la tienda, **número de WhatsApp**, Instagram, ciudad, moneda y formas de entrega.
- `productos.js` — los productos. Los que vienen son **ejemplos**: cámbialos por los tuyos.
  - `m`: `"tech"` o `"auto"` (tuning).
  - `sub`: sección (Cargadores, Forros, Audífonos, Luces, Interior…). Si creas una sección nueva, aparece sola.
  - `pr`: precio. Sin precio sale "Consultar precio".
  - `img`: foto (ej. `"img/forro-silicona.jpg"`; crea la carpeta `img/` aquí). Sin foto sale un ícono.
  - `op`: opciones a escoger, ej. `{"Color":["Negro","Rojo"]}`.
  - `pide`: dato que el cliente debe escribir, ej. `"Modelo de tu teléfono"` o `"Marca, modelo y año del carro"`.
  - `top: true`: sale en "Lo más pedido".

## Cómo funciona el pedido
El cliente agrega productos (con color, modelo de teléfono, etc.), llena sus datos, escoge la entrega y al tocar **Enviar pedido por WhatsApp** se abre el chat con el pedido ya escrito.

## Publicar cambios
Después de cambiar un archivo, sube el número `?v=` en `index.html` para que los teléfonos descarguen la versión nueva.
