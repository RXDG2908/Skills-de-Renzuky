# Voxel Skills para Roblox

Skills de [Claude Code](https://code.claude.com) que crean criaturas, armas y objetos voxel para Roblox: modelo de cubitos con
textura de stud, animaciones, efectos (VFX) y sonido (SFX). Le describes lo que quieres y Claude lo construye en Blender y lo
deja listo para Roblox Studio.

**English:** Claude Code skills that build voxel creatures, weapons and props for Roblox, with animation, VFX and SFX.
Copy the folders inside `skills/` to `~/.claude/skills/`, open a new Claude Code session and type `/voxel`.

![Katana de fuego](media/katana.gif)

## Comandos

| Comando | Para qué |
|---|---|
| `/voxel` | Menú: te pregunta qué quieres y abre la skill correcta |
| `/voxel-creatures` | Criaturas, mascotas y jefes, con animaciones |
| `/voxel-items` | Espadas, herramientas, pociones; en la mano o en primera persona |
| `/voxel-objects` | Cofres, puertas, muebles, vehículos |
| `/voxel-creatures-vfx` | Efectos: fuego, hielo, vacío, rayo, veneno y más; suaves, en cubos o mezcla |
| `/voxel-creatures-sfx` | Sonido 3D por capas, sincronizado con las animaciones |

También puedes escribirlo normal: *"hazme un dragón de hielo voxel en calidad ultra"*. Hay cinco calidades: bajo, normal,
medio, alto y ultra.

![Calidades](skills/voxel-creatures/examples/qualities.png)

## Qué te va a preguntar

Solo pregunta lo que no hayas dicho. Las opciones son ideas: en **"Otro"** escribes lo que quieras, o "elige tú".

| Pregunta | Opciones |
|---|---|
| **Cuál** | Ideas concretas para lo que pediste. "Un zorro de 3 colas" → espíritu de fuego, guardián de hielo, sombra del vacío, cachorro travieso |
| **Calidad** | Bajo, Normal, Medio, Alto, Ultra |
| **Efectos** | Cubos con stud · Lisos (brillo, humo y estelas, sin cubos) · Mezcla · Sin efectos |
| **Animaciones** (criaturas, puedes marcar varias) | Quieto/AFK · Caminar y correr · Ataques (aliento, rugido, golpe, mordida) · Volar |
| **Uso** (ítems) | En la mano · En primera persona · Flota para recoger · De exhibición |
| **Movimiento** (objetos) | Abrir y cerrar · Flota y gira · Quieto |
| **Elemento** (si lleva efectos) | Fuego, hielo, vacío, rayo, veneno, sagrado, agua, naturaleza, sangre |
| **Colores** | Varias paletas, o la tuya |
| **Para qué es** (criaturas) | Mascota · Montura · Enemigo común · Jefe. Decide el tamaño |
| **Sonido** | Al terminar te ofrece agregarlo, si no lo pediste antes |

| Calidad | Cubos en el lado más largo | Ideal para |
|---|---|---|
| Bajo | 24 | Bloques grandes, muchos a la vez |
| Normal | 40 | Mascotas |
| Medio | 64 | Enemigos |
| Alto | 100 | Jefes en pelea |
| Ultra | 180 | Un solo modelo de exhibición |

## Qué le puedes pedir

- **Todo de una vez, sin preguntas:** *"zorro de 3 colas de hielo, calidad alta, mascota, efectos lisos, que camine y ataque, con sonido"*
- **Algo simple:** *"cubos grandes, 3 colores, sin manchas ni efectos"*
- **Cambios después de verlo:** *"hazlo más cuadrado"*, *"cuernos más grandes"*, *"cambia el fuego a morado"*
- **Mejorar uno que hiciste con estas skills:** *"ponle efectos"*, *"agrégale sonido"*

## Qué no hace

- No quita la textura de stud del modelo: "con stud o lisos" es solo para los efectos.
- No copia modelos de otras personas ni personajes con marca registrada.
- No programa daño, vida ni misiones, y los vehículos todavía no se conducen.

## Rendimiento

Los modelos bajan solos el detalle de los efectos si la PC no da abasto. Aun así, **Ultra es para un solo modelo de exhibición**:
para un jefe en pelea usa Alto, y para muchos a la vez, Bajo o Normal.

## Requisitos

- [Claude Code](https://code.claude.com)
- [Blender](https://www.blender.org/download/) 4.2 o más nuevo (probado en 5.3)
- [Python](https://www.python.org/downloads/) 3
- Roblox Studio. Para que Claude importe y pruebe solo, conéctale el servidor MCP de Roblox Studio; sin él, importas el FBX tú.

## Instalación

Descarga el repositorio (**Code → Download ZIP**), descomprímelo y copia las carpetas que hay dentro de `skills/` en:

- Windows: `C:\Users\TU_USUARIO\.claude\skills\`
- Mac y Linux: `~/.claude/skills/`

Abre una sesión nueva de Claude Code y escribe `/voxel`.

## Ejemplos incluidos

En `skills/voxel-creatures/examples/`: el dragón Glaciar, una espada, un cofre, y la katana de fuego con su vaina. La katana
en primera persona está en `skills/voxel-items/scripts/first_person_setup.luau`: se saca con la tecla 1, la mirada sigue la
hoja y puedes caminar mientras tanto.

## Qué está probado y qué no

- Probado en Roblox Studio: el dragón completo (animación, efectos y sonido) y la katana en primera persona.
- Sin probar: partidas con varios jugadores reales, avatares R6, celular y mando. Los vehículos no se conducen.
- Las armas no hacen daño: eso va aparte, siempre en el servidor.

## Créditos y licencia

Ideas, dirección y pruebas: el autor de este repositorio. Código, modelos y documentación hechos junto con
[Claude](https://claude.com/claude-code) (Claude Opus 5.5), la IA de Anthropic.

Código con licencia [MIT](LICENSE). Los sonidos no están en el repositorio: se usan por su ID desde la biblioteca oficial de
Roblox, con sus condiciones. Las partículas propias están en `skills/voxel-creatures-vfx/textures/`; si los ID no te cargan,
súbelas a tu cuenta y cambia `ids.json`. Proyecto independiente, sin relación oficial con Roblox ni con Anthropic.

## Video



https://github.com/user-attachments/assets/eee18413-4e18-4985-967f-9897e7361fa2

