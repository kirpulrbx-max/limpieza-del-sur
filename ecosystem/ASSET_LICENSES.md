# Licencias de recursos externos (ASSET_LICENSES)

Todos los recursos externos del proyecto tienen licencia **CC0 1.0 (dominio público)**:
se pueden usar, modificar y distribuir, también con fines comerciales, sin atribución
obligatoria. Aun así se acredita a sus autores. No se ha usado ningún recurso extraído
de otros videojuegos ni ningún plugin o ejecutable externo.

Los modelos se descargaron en formato glTF con texturas PBR de 1K (albedo, normal GL,
ARM = oclusión/rugosidad/metal) y sus JPG se recomprimieron (calidad 82) para reducir tamaño.

## Modelos 3D — Poly Haven

| Recurso | Autor(es) | URL | Licencia | Descarga | Uso en el juego | Restricciones |
|---|---|---|---|---|---|---|
| fern_02 | Rob Tuytel, Rico Cilliers | https://polyhaven.com/a/fern_02 | CC0 1.0 | 2026-11-26 | Helecho Burbuja (planta) | Ninguna |
| anthurium_botany_01 | Rob Tuytel, Rico Cilliers | https://polyhaven.com/a/anthurium_botany_01 | CC0 1.0 | 2026-11-26 | Lirio Prisma (planta) | Ninguna |
| pachira_aquatica_01 | Rob Tuytel, Rico Cilliers | https://polyhaven.com/a/pachira_aquatica_01 | CC0 1.0 | 2026-11-26 | Árbol Aurora (planta) | Ninguna |
| shrub_sorrel_01 | Rico Cilliers | https://polyhaven.com/a/shrub_sorrel_01 | CC0 1.0 | 2026-11-26 | Vegetación decorativa | Ninguna |
| calathea_orbifolia_01 | Rob Tuytel, Rico Cilliers | https://polyhaven.com/a/calathea_orbifolia_01 | CC0 1.0 | 2026-11-26 | Vegetación decorativa y pabellón de cristal | Ninguna |
| flower_empodium | Jenelle van Heerden, Rico Cilliers | https://polyhaven.com/a/flower_empodium | CC0 1.0 | 2026-11-26 | Vegetación decorativa y objeto Flores | Ninguna |
| shrub_03 | Rico Cilliers | https://polyhaven.com/a/shrub_03 | CC0 1.0 | 2026-11-26 | Vegetación decorativa | Ninguna |
| moon_rock_02 | Rico Cilliers, Greg Zaal, Jenelle van Heerden | https://polyhaven.com/a/moon_rock_02 | CC0 1.0 | 2026-11-26 | Rocas decorativas | Ninguna |
| moon_rock_03 | Greg Zaal, Rico Cilliers, Jenelle van Heerden | https://polyhaven.com/a/moon_rock_03 | CC0 1.0 | 2026-11-26 | Rocas decorativas y objeto Piedra | Ninguna |
| moon_rock_06 | Greg Zaal, Jenelle van Heerden, Rico Cilliers | https://polyhaven.com/a/moon_rock_06 | CC0 1.0 | 2026-11-26 | Rocas decorativas | Ninguna |
| rock_09 | Jenelle van Heerden | https://polyhaven.com/a/rock_09 | CC0 1.0 | 2026-11-26 | Rocas decorativas | Ninguna |
| food_apple_01 | Oliver Harries | https://polyhaven.com/a/food_apple_01 | CC0 1.0 | 2026-12-01 | Objeto Frutos | Ninguna |
| dry_branches_medium_01 | Rico Cilliers | https://polyhaven.com/a/dry_branches_medium_01 | CC0 1.0 | 2026-12-01 | Objeto Madera | Ninguna |
| planter_pot_clay | Amal Kumar | https://polyhaven.com/a/planter_pot_clay | CC0 1.0 | 2026-12-01 | Objeto Compost | Ninguna |
| painted_wooden_bench | Kirill Sannikov | https://polyhaven.com/a/painted_wooden_bench | CC0 1.0 | 2026-12-01 | Estructura Banco de madera | Ninguna |
| island_tree_02 | Rob Tuytel, Rico Cilliers | https://polyhaven.com/a/island_tree_02 | CC0 1.0 | 2026-12-01 | Árboles de los islotes lejanos (geometría reducida de 1,07 M a 24 k triángulos con gltfpack; texturas a 512 px) | Ninguna |
| jacaranda_tree | Rob Tuytel, Rico Cilliers | https://polyhaven.com/a/jacaranda_tree | CC0 1.0 | 2026-12-01 | Árboles de los islotes lejanos (geometría reducida de 3,86 M a 39 k triángulos con gltfpack; texturas a 512 px) | Ninguna |

## Texturas — ambientCG

| Recurso | Autor | URL | Licencia | Descarga | Uso | Restricciones |
|---|---|---|---|---|---|---|
| Grass004 (1K, color + normal GL) | Lennart Demes (ambientCG) | https://ambientcg.com/view?id=Grass004 | CC0 1.0 | 2026-11-26 | Detalle de la superficie de las islas | Ninguna |
| Rock035 (1K, color + normal GL) | Lennart Demes (ambientCG) | https://ambientcg.com/view?id=Rock035 | CC0 1.0 | 2026-11-26 | Detalle de la base rocosa | Ninguna |

## Fuentes consultadas y no utilizadas

- **Sketchfab** y **Fab**: requieren cuenta y cada modelo tiene una licencia distinta; no se descargó nada sin poder verificarla.
- **itch.io**: los packs se descargan manualmente y muchas licencias no permiten redistribuirlos en un repositorio.
- **HDRI de Poly Haven**: se evaluó para la iluminación, pero el juego tiene ciclo día/noche con cielo procedural, que un HDRI estático no puede seguir.

## Recursos propios

Islas, estructuras, cristales, objetos procedurales, shaders (agua, cascada, cristal, hierba, cielo, nubes), iconos, emblema y audio se generan por código dentro del proyecto.

## Narración del prólogo — ElevenLabs

| Recurso | Voz | Generado | Licencia / uso | Archivos |
|---|---|---|---|---|
| Narración en español (frases 1-3) | «Damián - Deep, Rich and Resonant» (biblioteca de ElevenLabs), modelo eleven_v4 | 2026-12-01 con la cuenta de ElevenLabs del propietario del proyecto | Uso según los términos del plan de ElevenLabs de esa cuenta (los planes de pago permiten uso comercial; el gratuito exige atribución a ElevenLabs) | `assets/audio/narration/n1.mp3` a `n3.mp3` |

Las frases 4 a 6 no se pudieron generar porque la cuenta se quedó sin créditos; el juego
las muestra con subtítulos y cargará automáticamente `n4.mp3`, `n5.mp3` y `n6.mp3` si se añaden.
