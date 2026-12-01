# Auditoría y renovación visual (etapas 1-9)

Copia de seguridad previa: etiqueta git `backup-antes-rediseno-aaa` (commit `cfc1635`).

## 1. Estado encontrado

| Aspecto | Resultado de la auditoría |
|---|---|
| Motor | Godot **4.3-stable** (oficial), GDScript |
| Renderizador | Forward+ (Vulkan), MSAA 2x, sombras direccionales de 2048 px |
| Escenas | `main.tscn` (mundo) y `player.tscn`; el resto se construye por código desde datos `.tres` |
| Modelos | Helecho, lirio y árbol ya usaban Poly Haven; estructuras, coral, cristales y objetos eran procedurales con primitivas visibles |
| Materiales | StandardMaterial3D brillantes + shaders propios (agua, cristal, hierba, planta); sin perfiles de calidad |
| Iluminación | Sol + luna direccionales, cielo procedural, glow; **sin** SSAO, SSIL, SSR, SDFGI ni niebla volumétrica; tonemap Filmic |
| Texturas | 2 texturas de detalle 1K (ambientCG) + texturas 1K de los modelos |
| Interfaz | Tema azul genérico, título sencillo, ajustes dentro del menú sin pestañas |
| Objetos | No existía inventario de objetos: solo recursos numéricos |
| Rendimiento | Simulación a 5 Hz, MultiMesh en hierba/fauna/nubes; sin perfiles para equipos modestos |

## 2. Mejoras aplicadas

- **Iluminación y postprocesado**: ACES, glow moderado, SSAO, SSIL, SSR, SDFGI (perfil Ultra),
  niebla volumétrica teñida con el cielo, sombras de 1K-4K con 2 o 4 cortes según el perfil.
- **Perfiles de calidad** Baja / Media / Alta / Ultra + ajustes individuales (antialiasing
  FXAA/MSAA/TAA, sombras, GI, reflejos, niebla, densidad de vegetación, V-Sync, límite de FPS,
  resolución, escala de interfaz).
- **Escenario**: cascada que cae al vacío desde el estanque por un canal de cristal (shader de
  flujo con espuma y neblina), pabellón de cristal con jardín interior, más rocas y vegetación
  real con LOD por distancia.
- **Objetos y máquinas**: 18 objetos con modelo 3D propio, 4 estructuras nuevas (farola de
  cristal, banco, fuente, compostador), máquinas que se encienden y apagan.
- **Interfaz** rediseñada según los conceptos: cristal esmeralda, emblema de hoja en burbuja,
  menú principal con el mundo 3D de fondo, HUD reorganizado, ajustes con pestañas, inventario
  con arrastrar y soltar, iconos renderizados desde los modelos reales.
- **Accesibilidad**: tamaño de interfaz, tres modos daltónicos, intensidad de efectos,
  reasignación de teclas.

## 3. Lo que NO se hizo (y por qué)

- **Sketchfab / Fab / itch.io**: no se descargó nada; requieren cuenta y licencias individuales
  que no se pueden verificar de forma automática (ver ASSET_LICENSES.md).
- **HDRI**: incompatible con el ciclo día/noche dinámico; se mantiene el cielo procedural.
- **Catálogo completo de los conceptos** (14 herramientas, 17 máquinas, 8 criaturas, todos los
  recursos): se priorizó la calidad, como pedía el encargo. La arquitectura (ItemDef, recetas,
  costes con objetos, producción de objetos por máquinas) permite añadir más solo con datos.
- **Idioma y subtítulos**: el juego solo está en español y no tiene diálogos hablados, así que
  esas opciones no se muestran para no dejar controles sin función.
- **Rendimiento en GPU real**: las pruebas visuales se hicieron con renderizado por software
  (lavapipe, 2-3 FPS); hay que medir FPS en un equipo con tarjeta gráfica.
