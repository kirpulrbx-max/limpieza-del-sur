// ===== CONFIGURACIÓN DE LA TIENDA =====
// Edita este archivo para cambiar vendedores y datos de la empresa.

window.CONFIG = {
  empresa: "Productos de Limpieza del Sur C.A.",
  rif: "J-40785166-7",

  // Vendedores que reciben los pedidos por WhatsApp.
  // El número va con código de país y SIN "+", espacios ni guiones (ej: 584141234567).
  vendedores: [
    { nombre: "Vendedor 1", whatsapp: "584122205570" },
    { nombre: "Vendedor 2", whatsapp: "584128211031" },
  ],

  // Ventana emergente al abrir la página. Al tocar la imagen lleva a esa sección.
  // Para quitarla, borra estas líneas o pon promo: null.
  promo: { img: "img/promo-combo-limpieza.jpg", seccion: "Limpieza", texto: "Combo limpieza del hogar a 3.20$" },
};
