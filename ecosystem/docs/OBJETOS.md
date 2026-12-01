# Catálogo de objetos

Datos en `data/items.tres` (ItemDef) y `data/recipes.tres` (RecipeDef). Cada objeto tiene modelo
3D (Poly Haven o procedural), icono renderizado desde ese modelo, rareza, descripción y, si
corresponde, efecto de uso. Todos se guardan con la partida.

| Objeto | Rareza | Cómo se consigue | Uso |
|---|---|---|---|
| Hojas | Común | Junto a plantas maduras; al cosechar floraciones | Compost, biomasa |
| Madera | Común | Ramas en las islas | Banco, farola, compostador |
| Piedra | Común | Rocas pequeñas en las islas | Fuente, compostador, núcleo |
| Minerales | Poco común | Junto a los cristales de luz | Farola, fuente, cristal de energía |
| Flores | Poco común | Con vitalidad > 30 % | Nutrientes, frutos |
| Frutos | Poco común | Bajo los Árboles Aurora; fabricación | Usar: 30 s de producción de esencia |
| Algas | Poco común | Orillas de los estanques | Biomasa |
| Hongos luminosos | Raro | Solo de noche | Semilla rara |
| Compost | Común | Fabricación; Compostador | Usar en planta: +25 % de crecimiento y salud completa |
| Nutrientes naturales | Poco común | Fabricación | Usar en planta madura: floración inmediata |
| Biomasa | Común | Fabricación | Usar: +40 de oxígeno |
| Cristal de energía | Raro | Fabricación | Usar: +50 de luz; ingrediente del núcleo |
| Núcleo energético | Épico | Fabricación | Usar en estructura: producción x2 durante 3 min |
| Fragmento de tecnología | Épico | Cerca de las estructuras | Núcleo energético |
| Semilla rara | Raro | 8 % al cosechar floraciones; fabricación | Plantar la Flor Bioluminiscente |
| Semilla legendaria | Legendario | 1 % al cosechar floraciones | Usar: +10 % de esencia permanente |
| Huevo de criatura | Épico | Junto a nidos con 8 o más mariposas | Usar: nacen 3 mariposas |
| Reliquia natural | Mítica | Oculta tras los cristales de la Isla Cristalina (una por ciclo) | Usar: +15 % de biodiversidad permanente |

Los objetos épicos o mejores muestran un haz de luz visible a distancia.

## Recetas

| Resultado | Ingredientes | Tiempo | Energía (luz) | Requisito |
|---|---|---|---|---|
| Compost | 4 hojas + 5 agua | 6 s | 0 | — |
| 2 Biomasa | 3 hojas + 1 alga | 5 s | 2 | — |
| Nutrientes | 1 compost + 2 flores | 10 s | 5 | Botánica |
| Cristal de energía | 3 minerales | 12 s | 25 | Óptica |
| Núcleo energético | 3 cristales + 2 piedras + 1 fragmento | 30 s | 40 | Automatización I |
| Semilla rara | 3 semillas + 1 nutrientes + 1 hongo | 20 s | 10 | Botánica, nivel 3 |
| Frutos | 2 flores + 10 agua | 15 s | 5 | Botánica |

## Estructuras con coste en objetos

| Estructura | Coste | Efecto |
|---|---|---|
| Farola de cristal | 40 esencia, 2 madera, 2 minerales | +0,15 luz/s, ilumina la noche, se puede apagar |
| Banco de madera | 4 madera | +1 biodiversidad |
| Fuente de cristal | 120 esencia, 6 piedra, 3 minerales | +0,4 agua/s, +1,5 biodiversidad |
| Compostador | 180 esencia, 5 madera, 3 piedra | 1 compost cada 45 s, se puede apagar |

## Añadir un objeto nuevo

1. Añade un `ItemDef` a `data/items.tres` (en el inspector de Godot) con un `model`
   `asset:<id_poly_haven>` o un modelo procedural de `scripts/world/item_visuals.gd`.
2. Opcional: añade una regla de aparición en `scripts/world/item_spawner.gd` (`RULES`),
   una receta en `data/recipes.tres` o un coste `"item:<id>"` en cualquier estructura o planta.
3. El icono se genera solo al arrancar.
