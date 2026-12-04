# Registro de desarrollo por fases

Cada fase se comprobó con Godot 4.3: importación del proyecto sin errores de script,
pruebas headless de sistemas (`tests/test_runner.tscn`) y partida automatizada con render
real Vulkan (`--autotest`, capturas de pantalla).

| Fase | Contenido | Estado |
|---|---|---|
| 1. Proyecto y mundo 3D | Proyecto Godot 4.3 Forward+, autoloads, islas flotantes procedurales (terreno con ruido, contorno irregular, base rocosa con vetas luminosas, estanque), cielo por shader, nubes, islotes decorativos | ✅ |
| 2. Movimiento e interacción | Primera persona (aceleración, carrera, salto, balanceo de cámara, pasos), rayo de interacción con indicaciones, mantener para acciones continuas o de eliminación, reaparición al caer al vacío | ✅ |
| 3. Primer recolectable | Agua del estanque, luz de cristales, rocío, motas de luz, semillas flotantes, burbujas de oxígeno, imán del recolector | ✅ |
| 4. Economía incremental | Recursos con capacidad, producción/consumo por segundo, costes exponenciales, formato de números grandes, nivel del ecosistema, misiones | ✅ |
| 5. Ecosistema dinámico | Cadena agua+luz → flora → oxígeno/esencia → fauna → polen/perlas/biodiversidad, salud, marchitamiento, extinción, sobrepoblación, equilibrio, vitalidad visual, día/noche | ✅ |
| 6. Mejoras y automatización | 14 mejoras, 5 mejoras permanentes, condensadores, prismas, dron sembrador, torre recolectora, nidos | ✅ |
| 7. Interfaz | HUD Aero (recursos y tasas, nivel, vitalidad, equilibrio, biodiversidad, reloj, objetivo, avisos, mira, barra de semilla/construcción, notificaciones), menú con 11 pestañas, árbol tecnológico dibujado, mapa, estadísticas, ajustes, título, diálogos | ✅ |
| 8. Expansión y desbloqueos | Expansión de la Isla Origen (×5, +4 parcelas cada una), 3 biomas, puentes de luz animados, cúpulas de bloqueo, especies exclusivas de bioma, renacimiento | ✅ |
| 9. Efectos visuales y sonido | Agua refractiva con espuma, cristal iridiscente, hierba con viento, hojas con barniz, glow, partículas (salpicaduras, floraciones, burbujas, luciérnagas), audio sintetizado y música generativa | ✅ |
| 10. Guardado, optimización y pruebas | JSON + copia de seguridad, autoguardado, progreso offline configurable, ajustes persistentes, MultiMesh, cachés de material, actualizaciones limitadas, pruebas automatizadas | ✅ |

## Problemas encontrados y corregidos durante las pruebas

- **Economía desbocada**: la simulación de balance mostró nivel 15 en 28 min porque
  Fotosíntesis era multiplicativa (×1,25^n, llegaba a ×400). Pasó a aditiva (+30 %/nivel),
  la polinización y la bonificación de fauna se redujeron, los niveles escalan ×6 y la
  fórmula de Ecos se suavizó.
- **Terreno blanco**: la franja de arena del estanque dependía de la altura y cubría casi
  toda la isla (el agua está a la misma altura que el terreno). Ahora depende de la
  distancia al estanque.
- **Menú vacío**: el contenedor del menú tenía tamaño cero (anclas sin offsets); se usa
  `set_anchors_and_offsets_preset`.
- **Indicación de interacción descentrada**: se ancló a todo el ancho de pantalla.
- **Colisión en modo headless**: `create_trimesh_shape()` depende del renderizador; la
  colisión del terreno se genera ahora desde los mismos triángulos de la malla.
- **Warnings tratados como errores** (inferencia desde Variant): tipos explícitos.
- **Hilo de audio al cerrar**: se espera la tarea del pad ambiental en `_exit_tree`.

## Resultados de la última ejecución

- `test_runner`: **104 comprobaciones, 0 fallos** (formato, datos, bucle inicial,
  desequilibrio, tecnología, estructuras, fauna, expansión, automatización, guardado,
  offline, renacimiento y simulación de balance de 40 min).
- `autoplay` con render real: **0 fallos** — movimiento, agua con E, semilla, plantar,
  regar, madurar, producción automática, compra desde el menú, todas las pestañas,
  investigación, expansión, colocación en modo construcción, fauna, cambio de vitalidad
  (7 % → ~67 %), día/atardecer/noche, puente y visita a la Isla Cristalina, guardar y cargar
  con reconstrucción del mundo.

## Limitaciones conocidas / siguientes pasos

- Las pruebas visuales se ejecutaron con renderizado por software (lavapipe, ~3 FPS);
  falta medir FPS en GPU real.
- Sin reasignación de teclas desde el menú (las acciones usan teclas físicas, válidas en
  QWERTY y AZERTY) ni soporte de mando.
- El contenido de la Isla Laguna (Coral Aéreo, Medusas) existe y es funcional, pero el
  tramo final de la progresión necesita más contenido y ajuste fino con jugadores reales.
- La música es un pad generativo sencillo; podría ampliarse con capas según el bioma.

---

# Iteración 2 — Renovación visual, interfaz y sistema de objetos

Ver también [AUDITORIA.md](AUDITORIA.md) y [OBJETOS.md](OBJETOS.md).

| Etapa | Contenido | Estado |
|---|---|---|
| 1. Auditoría | Informe de estado y lista de mejoras; copia de seguridad (`backup-antes-rediseno-aaa`) | ✅ |
| 2. Assets | 15 modelos y 2 texturas CC0 de Poly Haven y ambientCG, con autor, URL y fecha en ASSET_LICENSES.md | ✅ |
| 3. Materiales | PBR de los modelos (albedo, normal, ARM), variantes de marchitamiento compartidas, cristal, metal pulido y emisivos | ✅ |
| 4. Iluminación | ACES, SSAO, SSIL, SSR, SDFGI (Ultra), niebla volumétrica, sombras por perfil | ✅ |
| 5. Agua y vegetación | Shader de cascada con flujo y espuma, canal de cristal, neblina; vegetación real con LOD | ✅ |
| 6. Isla principal | Cascada al vacío, pabellón de cristal con jardín, rocas y vegetación compuestas por zonas | ✅ |
| 7. Interfaz | Menú principal, HUD, ajustes con 5 pestañas, inventario con arrastrar y soltar, fabricación, iconos 3D | ✅ |
| 8. Optimización | Perfiles Baja/Media/Alta/Ultra, LOD por distancia, iconos renderizados una sola vez, materiales cacheados | ✅ |
| 9. Pruebas | 167 comprobaciones headless + partida automatizada con render real (0 fallos) | ✅ |

Pendiente: medir rendimiento en GPU real y ampliar el catálogo (más herramientas, máquinas y criaturas) sobre la arquitectura ya creada.

---

# Iteración 3 — Prólogo narrado, mundo con semilla y vida ambiental

| Elemento | Detalle | Verificación |
|---|---|---|
| Prólogo | 6 escenas: continente vivo → degradación (vitalidad 100 % → 0 %) → terremoto (temblor de cámara, retumbo procedural, fragmentos que caen) → islas que se separan hasta su posición real → isla inicial con la semilla de esperanza → transición a la cámara del jugador. Franjas de cine, subtítulos, se puede saltar | Capturas de las 6 escenas con render real (`tests/intro_shots.gd`) |
| Narrador | Voz de ElevenLabs para las frases 1-3; las 4-6 con subtítulos (sin créditos en la cuenta) | Archivos en `assets/audio/narration/` |
| Semilla | `IslandLayout` deriva toda la geometría de `noise_seed + semilla del mundo`: FBM con domain warp, crestas, montaña, costa irregular; valle fértil plano para las parcelas | 6 pruebas nuevas: determinismo, variación, altura, parcelas en terreno suave |
| Islas más grandes | Origen 22 m (antes 14), Cristalina 19 m, Laguna 24 m; malla de 44 × 144 + 20 anillos de roca | Partida automática completa |
| Vida ambiental | Bandadas de aves (vitalidad > 40 %), cantos procedurales de día, sonido 3D del agua en estanques y cascada | Compilación y partida automática |
