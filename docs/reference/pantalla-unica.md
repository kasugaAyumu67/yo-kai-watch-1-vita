# Pantalla única: referencias y estado (Yo-kai Watch 1, Vita)

## Qué se cambió en esta entrega

- **Sin bandas negras cuando se muestra la pantalla inferior entera** (SELECT, escenas `BACKDROP` y `DUAL`, combates
  con el HUD apagado). Antes la pantalla de 4:3 quedaba centrada a 725 píxeles de los 960, con 117 píxeles negros a cada
  lado. Ahora la misma imagen cubre toda la pantalla a la **mitad de brillo**, y la imagen real queda en su sitio sin
  estirar. Cambios en `vita/src/layout.h` (`SIDE_LIGHT`, `whole_display()`), `vita/src/frontend_vita.cpp` (camino CPU
  `display_loop` y camino GPU `display_loop_gpu`), y comprobación nueva en `vita/tests/layout_test.cpp`.
- Compilado y probado en PC (Linux, g++ con `-Wall -Wextra`): `layout_test` pasa con 0 fallos.
- **No probado en Vita**: `frontend_vita.cpp` necesita los headers de la consola. Hay que revisar en la consola el
  aspecto del relleno (que no sea demasiado llamativo) y el consumo.

## Lo que queda (y por qué no se pudo hacer aquí)

La pantalla única completa depende de reconocer escenas por **texturas**. Los identificadores de los menús (Yo-kai Pad),
del minimapa, de la ventana de preguntas y del Yo-kai Watch son los de **Yo-kai Watch 2**
(`vita/src/layout.cpp`, `MINIMAP`, `WINDOW`, `PAD`, `WATCH`). Sin el volcado de Yo-kai Watch 1 no se pueden sacar los
de la primera entrega. Para hacerlo:

1. Con el volcado en un PC, usar `vita/tests` (`run_hud_test.bat`, `run_layout_test.bat`) o el dibujo de texturas del
   runtime (`runtime/src/video`) para listar las texturas de la pantalla inferior en el menú, el minimapa, una pregunta
   y el Yo-kai Watch.
2. Sustituir los identificadores en `layout.cpp` y, si hace falta, en `hud.cpp` (`asks`).
3. Repetir `layout_test` y `hud_test`.

Hasta entonces, las escenas se clasifican sólo por el número de dibujos, y el HUD se comporta de forma distinta.

## Referencias encontradas

| Referencia | Qué aporta | Cómo se usa aquí |
|---|---|---|
| **Azahar, port a Vita** (`src/citra_vita/screen_layout.cpp`, en el zip `azahar-master`) | Cada pantalla es una transformación afín sobre 960x544. El modo "Single Screen" pone la superior sola; con `WiderThan3ds` la superior ocupa toda la pantalla estirada de 5:3 a 16:9 (un 6 %). | Confirma que estirar la superior un poco es lo que hace Azahar. La inferior sola no se estira aquí, para no deformar el texto. |
| **DekUI** (Majora's Mask 3D, `tgacquin/mm3d-dekui`) | Pantalla única completa: los elementos táctiles de la inferior pasan a las esquinas de la superior, y los menús salen como ventanas encima del juego. Mantener ZR y pulsar SELECT muestra u oculta el minimapa. | Es el mismo enfoque que ya usa el port de Yo-kai (los signos de la inferior en los bordes de la superior). |
| **msr2ds** (Metroid Samus Returns, `gminustwo/msr2ds`, basado en Azahar) | Pantalla única 16:9. Reduce el mundo 3D un 15/16 en horizontal en vez de deformar la imagen. | Idea para una futura opción de "mundo 3D más ancho". No implementada. |
| **Yo-kai Watch 1 para Switch** (Level-5, 2019) | La versión oficial ya es de pantalla única: batallas y minijuegos pasan a controles estándar, con controles táctiles opcionales en modo portátil. | Confirma que el diseño de pantalla única de la primera entrega existe; no hay código público. |
| **Azahar, `Layout`** (`src/core/frontend/framebuffer_layout.cpp`) | Modos de escritorio: `Stretch` (estira la pantalla a la ventana), `Default` (centra con bandas) y, con estirado activado, un margen configurable por pantalla. | Justifica que la opción de estirar exista, aunque aquí se prefiere no deformar. |

Los ports de Yo-kai Watch 2 y 3 que se citan en `docs/reference/yw2-port-notes.md` (modo de pantalla única de la 3 en PC)
son la referencia de los signos que se reubican en los bordes.

## Mod de pantalla única (GameBanana 766609)

El mod se aplica con `vita/build_game.sh --single-screen <carpeta del xdelta>` (ver README). Trae la ROM modificada
con su código, así que el código de la consola ya lo tiene.

Tacto: Azahar pone las dos pantallas del mod estiradas al mismo tamaño, y el dedo se pasa con la inversa de la
transformación de la inferior (`src/citra_vita/emu_window_vita.cpp`, `touch_from_display`). En el port, con el mod, la
inferior ocupa los 960x544 de la Vita (`whole_display()`), y el dedo se pasa a 320x240 con esa misma escala (lo que ya
hacía `Director::act` para la inferior). Sin el mod no cambia nada.

Lo que no sabemos sin la consola: qué dibuja la inferior del mod (si algo) y si las escenas de Yo-kai Watch 1 se
clasifican bien con el mod (las texturas de referencia siguen siendo las de Yo-kai Watch 2).
