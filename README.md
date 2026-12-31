# yo-kai-watch-1-vita

Port de **Yo-kai Watch** (3DS, la primera entrega) a PS Vita. Usa como base el port de Yo-kai Watch 2
(`yokai-watch-2-vita`), que es [Clockwork](https://github.com/watchmakerers/clockwork) (MIT) con la capa de
la Vita, adaptado a la primera entrega. Clockwork recompila el código ARM del juego a C, y lo compila para la
Vita: no es un emulador.

Este repositorio **no contiene nada del juego**: ni su código ni sus archivos. Cada jugador usa su propia copia
descifrada de su cartucho.

## Qué produce

| Archivo | Qué es | Dónde va en la consola |
|---|---|---|
| `yokai-watch-1-vita.vpk` | La aplicación, igual para todas las versiones. Se compila en GitHub Actions. | Se instala con VitaShell |
| `yw1_eur.suprx` (o el de tu versión) | El código del juego, hecho desde **tu** volcado | `ux0:data/ykw1/rom/` |
| tu volcado `.3ds` | Tu copia del cartucho, descifrada (GodMode9) | `ux0:data/ykw1/rom/` |

Versiones reconocidas (`runtime/src/frontend/games.h`): USA (`yw1`), Europa (`yw1_eur`), Japón (`yw1_jpn`) y Corea (`yw1_kor`).

## Compilar con GitHub Actions

El flujo está en `.github/workflows/vita.yml`:

- **Aplicación (`application`)**: se compila sola en cada `push` que toque `vita/`, `runtime/` o `tools/`. El
  `.vpk` queda como artefacto `yokai-watch-1-vita` en la pestaña del run.
- **Código del juego (`game`)**: se lanza a mano (*Actions → vita → Run workflow* → marcar `game`). Descarga el
  volcado desde la dirección del secreto `YW1_DUMP_URL`, hace el código y guarda el `.suprx` como artefacto
  durante un día. Para usarlo, el secreto tiene que existir en *Settings → Secrets and variables → Actions*.

Para hacerlo a mano en un PC, Linux: `vita/build_game.sh <volcado.3ds>` (o `vita/build_game.ps1` en Windows).

## Estado

| Parte | Estado |
|---|---|
| La aplicación se compila en GitHub Actions y empaqueta `clockwork.vpk` | **Comprobado** en la rama `vita-yw1` (run `52982332517`) |
| Portada de la aplicación con tus `icon0.png`, `pic0.png`, `bg0.png`, `frame1.png` y `template.xml` | Incluida; no vista en la consola |
| Código del juego generado desde un volcado de Yo-kai Watch 1 | **Sin probar**: no hay volcado en este repositorio |
| Arranque y juego en una Vita real | **Sin probar** |
| 30 fps estables | **Sin medir** en Yo-kai Watch 1. Las optimizaciones vienen del port de la 2 (en su consola: calle a unas 29,5 imágenes por segundo tras la corrección); hay que comprobarlo con el journal |
| Menús, minimapa y la lupa de Yo-kai | Ver abajo: **no activos** en esta entrega |

### Lo que viene del port de Yo-kai Watch 2 y no es válido para la primera entrega

Algunas partes detectan las escenas por **texturas concretas**, cuyos identificadores (hashes) son los de
Yo-kai Watch 2. Ahí se cambian por otros (`vita/src/layout.cpp`, `vita/src/hud.cpp`):

- detección de los menús (el Yo-kai Pad), del minimapa y del Yo-kai Watch por debajo;
- los ajustes de la lupa Yo-kai y del desenfoque al empezar un combate (`vita/src/gxm/renderer.cpp`).

Mientras no se identifiquen las texturas de la primera entrega, la pantalla inferior se clasifica sólo por el
número de dibujos, y esos casos se comportan de forma distinta. Las optimizaciones del motor (memoria paginada,
renderizado por la GPU, sonido, gestión de texturas) son comunes y se mantienen.

Los textos de idioma se buscan por el patrón `_lg_` de los archivos del juego; el nombre real de los archivos de
Yo-kai Watch 1 no se ha comprobado.

## Para medir los 30 fps

El journal de la consola está en `ux0:data/ykw1/log.txt` y muestra `real frames/s (30 at most)`. Hay que anotar
esa cifra en la calle, en un combate y en un menú, y compararla con el objetivo de 30.

## Mod de pantalla única (GameBanana 766609)

El mod *Yo-kai Watch - Single Screen* pone todo el juego en una pantalla 16:9. Trabaja sobre la ROM, así que el port
lo usa **haciendo el código desde la ROM ya modificada** (el código del mod entra en el `.suprx`) y el resto de
archivos se leen de esa copia en la consola. Solo funciona con la versión USA y la EUR, sin actualización instalada.

En el PC, con tu copia original (la misma que usarías sin mod) y la carpeta *2 - Delta Patch* del mod:

    vita/build_game.sh <tu_copia.3ds> [carpeta de trabajo] --single-screen "<carpeta 2 - Delta Patch del mod>"

El script comprueba el SHA-1 de la copia (si no es la original, se para), aplica el xdelta con `xdelta3` (hay que
tenerlo instalado) a una copia nueva en `rom/`, hace el código desde esa copia y escribe `rom/mod.txt`. A la consola
van la copia modificada (la que indica el script), el `.suprx` y `mod.txt`, en `ux0:data/ykw1/rom/`. La copia original
no se toca.

En la Vita, con `mod.txt`, todo se dibuja en la pantalla superior y el tacto de la inferior se reparte por toda la
pantalla, estirada, como hace Azahar con el mod: el punto de la Vita se pasa a los 320x240 de la pantalla táctil de la
DS con la misma escala en los dos ejes (`vita/src/layout.cpp`, `Director::act`). SELECT no cambia de pantalla. Para
jugar sin el mod con la misma copia, `mod=off` en `config.txt`.

Estado: el mapeo del tacto y el modo se comprueban en `vita/tests/layout_test.cpp` (en PC). **No probado en la Vita ni
con la ROM**: hay que comprobar el tacto y que las escenas se clasifican igual (las texturas de Yo-kai Watch 2 siguen
sin cambiar, ver abajo).

## Pantalla única

Ver `docs/reference/pantalla-unica.md`: qué se cambió (la pantalla inferior entera ya no deja bandas negras a los lados), qué falta (identificar las texturas de Yo-kai Watch 1: sin el volcado no se puede), y las referencias usadas (Azahar, DekUI, msr2ds, la versión de Switch).

## Notas

- `docs/reference/yw2-port-notes.md`: las notas completas del port de Yo-kai Watch 2 (en francés), con las
  mediciones y las razones de cada optimización.
- `docs/INSTALL_BY_HAND.md`, `docs/ARCHITECTURE.md`: cómo está hecha la recompilación y la aplicación.
- Se ha quitado el instalador de Windows de Yo-kai Watch 2 (su tabla de versiones era de esa entrega).
- Los archivos de `vita/tests/` siguen usando nombres de ejemplo de Yo-kai Watch 2; no afectan al juego.
