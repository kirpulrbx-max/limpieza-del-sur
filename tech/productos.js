// ===== PRODUCTOS =====
// Cada producto es una línea. Campos:
//   id    código único (no lo repitas)
//   n     nombre
//   m     mundo: "tech" o "auto"
//   sub   sección dentro del mundo (ej. "Cargadores")
//   d     descripción corta (opcional)
//   pr    precio (opcional; si no lo pones, sale "Consultar precio")
//   img   foto, ej. "img/cargador-20w.jpg" (opcional; si no hay, sale un ícono)
//   op    opciones que el cliente escoge, ej. {"Color":["Negro","Blanco"]} (opcional)
//   pide  texto que el cliente debe escribir, ej. "Modelo de tu teléfono" (opcional)
//   top   true = aparece en "Lo más pedido" (opcional)
//
// Los productos de abajo son EJEMPLOS: cámbialos por los tuyos.

window.PRODUCTOS = [
  // ---------- TECH ----------
  {"id":"T-001","n":"Cargador rápido USB-C 20W","m":"tech","sub":"Cargadores","d":"Carga rápida para iPhone y Android.","op":{"Color":["Blanco","Negro"]},"top":true},
  {"id":"T-002","n":"Cargador rápido 33W doble puerto (USB-C + USB-A)","m":"tech","sub":"Cargadores","d":"Carga dos equipos a la vez."},
  {"id":"T-003","n":"Cargador para carro 2 puertos","m":"tech","sub":"Cargadores","d":"Para el encendedor del vehículo, carga rápida."},
  {"id":"T-004","n":"Cargador inalámbrico 15W","m":"tech","sub":"Cargadores","d":"Base magnética compatible con MagSafe y Qi."},
  {"id":"T-005","n":"Cable USB-C a USB-C 1 m","m":"tech","sub":"Cables","d":"Trenzado, carga rápida 60W.","op":{"Largo":["1 m","2 m"]}},
  {"id":"T-006","n":"Cable USB-C a Lightning (iPhone)","m":"tech","sub":"Cables","op":{"Largo":["1 m","2 m"]},"top":true},
  {"id":"T-007","n":"Cable micro USB","m":"tech","sub":"Cables","d":"Para equipos Android de modelos anteriores."},
  {"id":"T-008","n":"Cable 3 en 1 (USB-C, Lightning y micro USB)","m":"tech","sub":"Cables"},

  {"id":"T-010","n":"Forro de silicona","m":"tech","sub":"Forros","d":"Suave al tacto, interior de gamuza.","op":{"Color":["Negro","Azul","Rojo","Rosado","Verde","Morado"]},"pide":"Modelo de tu teléfono","top":true},
  {"id":"T-011","n":"Forro transparente antigolpes","m":"tech","sub":"Forros","d":"Esquinas reforzadas, no se pone amarillo.","pide":"Modelo de tu teléfono"},
  {"id":"T-012","n":"Forro MagSafe transparente","m":"tech","sub":"Forros","d":"Con anillo magnético.","pide":"Modelo de tu teléfono"},
  {"id":"T-013","n":"Forro tipo cartera","m":"tech","sub":"Forros","d":"Con tarjetero y tapa.","op":{"Color":["Negro","Marrón"]},"pide":"Modelo de tu teléfono"},
  {"id":"T-014","n":"Forro uso rudo (militar)","m":"tech","sub":"Forros","d":"Con soporte de anillo.","pide":"Modelo de tu teléfono"},
  {"id":"T-015","n":"Vidrio templado 9H","m":"tech","sub":"Protectores de pantalla","d":"Borde completo.","op":{"Tipo":["Normal","Privacidad (antiespía)"]},"pide":"Modelo de tu teléfono","top":true},
  {"id":"T-016","n":"Protector de cámara","m":"tech","sub":"Protectores de pantalla","pide":"Modelo de tu teléfono"},

  {"id":"T-020","n":"Audífonos inalámbricos tipo AirPods","m":"tech","sub":"Audífonos","d":"Bluetooth 5.3 con estuche de carga.","top":true},
  {"id":"T-021","n":"Audífonos de diadema Bluetooth","m":"tech","sub":"Audífonos","d":"Plegables, con micrófono.","op":{"Color":["Negro","Blanco","Azul"]}},
  {"id":"T-022","n":"Audífonos con cable","m":"tech","sub":"Audífonos","op":{"Conector":["3.5 mm","USB-C","Lightning"]}},
  {"id":"T-023","n":"Audífonos deportivos","m":"tech","sub":"Audífonos","d":"Con gancho a la oreja, resistentes al sudor."},
  {"id":"T-024","n":"Corneta Bluetooth portátil","m":"tech","sub":"Audífonos","d":"Resistente al agua, con luces."},

  {"id":"T-030","n":"Power bank 10.000 mAh","m":"tech","sub":"Power banks","d":"Carga rápida, pantalla de nivel.","op":{"Color":["Negro","Blanco"]},"top":true},
  {"id":"T-031","n":"Power bank 20.000 mAh","m":"tech","sub":"Power banks","d":"Carga hasta 4 veces el teléfono."},
  {"id":"T-032","n":"Power bank magnético MagSafe 5.000 mAh","m":"tech","sub":"Power banks"},

  {"id":"T-040","n":"Smartwatch","m":"tech","sub":"Más tech","d":"Notificaciones, pasos y ritmo cardíaco.","op":{"Color":["Negro","Rosado","Plateado"]}},
  {"id":"T-041","n":"Soporte de celular para carro","m":"tech","sub":"Más tech","op":{"Tipo":["Rejilla de aire","Magnético","Parabrisas"]}},
  {"id":"T-042","n":"Aro de luz LED con trípode","m":"tech","sub":"Más tech","d":"Para fotos, videos y en vivo."},
  {"id":"T-043","n":"Adaptador USB-C a 3.5 mm","m":"tech","sub":"Más tech"},
  {"id":"T-044","n":"Memoria micro SD","m":"tech","sub":"Más tech","op":{"Capacidad":["32 GB","64 GB","128 GB"]}},

  // ---------- TUNING (solo estético) ----------
  {"id":"A-001","n":"Luces LED ambientales para interior","m":"auto","sub":"Luces","d":"Tiras RGB con control desde el teléfono.","top":true},
  {"id":"A-002","n":"Luz LED para pies (footwell)","m":"auto","sub":"Luces","d":"4 tiras, cambia de color con la música."},
  {"id":"A-003","n":"Bombillos LED para placa y cabina","m":"auto","sub":"Luces","d":"Luz blanca, el par.","pide":"Marca, modelo y año del carro"},
  {"id":"A-004","n":"Proyector de logo para puertas","m":"auto","sub":"Luces","d":"Proyecta el logo al abrir la puerta.","pide":"Marca del carro"},

  {"id":"A-010","n":"Cubre volante deportivo","m":"auto","sub":"Interior","op":{"Color":["Negro","Negro/rojo","Negro/azul","Fibra de carbono"]},"top":true},
  {"id":"A-011","n":"Pomo de cambios deportivo","m":"auto","sub":"Interior","op":{"Estilo":["Aluminio","Cristal","Fibra de carbono"]}},
  {"id":"A-012","n":"Alfombras de goma (juego de 4)","m":"auto","sub":"Interior","pide":"Marca, modelo y año del carro"},
  {"id":"A-013","n":"Forros para asientos","m":"auto","sub":"Interior","op":{"Color":["Negro","Negro/rojo","Negro/gris"]},"pide":"Marca, modelo y año del carro"},
  {"id":"A-014","n":"Ambientador de rejilla","m":"auto","sub":"Interior","op":{"Aroma":["Carro nuevo","Vainilla","Black ice"]}},

  {"id":"A-020","n":"Stickers / calcomanías JDM","m":"auto","sub":"Exterior","d":"Vinilo resistente al sol y al agua.","top":true},
  {"id":"A-021","n":"Vinil fibra de carbono (por metro)","m":"auto","sub":"Exterior","op":{"Color":["Negro","Plateado","Rojo"]}},
  {"id":"A-022","n":"Spoiler / alerón trasero","m":"auto","sub":"Exterior","pide":"Marca, modelo y año del carro"},
  {"id":"A-023","n":"Labio delantero (splitter) universal","m":"auto","sub":"Exterior"},
  {"id":"A-024","n":"Emblemas y logos","m":"auto","sub":"Exterior","d":"Metálicos, con adhesivo 3M.","pide":"¿Qué emblema buscas?"},
  {"id":"A-025","n":"Aletas de tiburón para el techo","m":"auto","sub":"Exterior","op":{"Color":["Negro","Blanco","Plateado"]}},

  {"id":"A-030","n":"Tapas de válvula (juego de 4)","m":"auto","sub":"Rines","op":{"Color":["Rojo","Azul","Negro","Dorado"]}},
  {"id":"A-031","n":"Tapacubos / copas de rin","m":"auto","sub":"Rines","op":{"Rin":["13\"","14\"","15\"","16\""]}},
  {"id":"A-032","n":"Pintura para cálipers","m":"auto","sub":"Rines","op":{"Color":["Rojo","Amarillo","Azul"]}},
];
