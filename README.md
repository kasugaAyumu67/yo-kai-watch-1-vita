# Yo-kai Watch 1: port Android recompilado

Port de *Yo-kai Watch 1* a partir de la versión oficial de Android, usando el
kit [androidrecomp](third_party/androidrecomp) (MIT).

Este `main` reemplaza el port anterior a PS Vita. Ese trabajo quedó en la rama
`clockwork-port`.

## Estado

**Hito 1 — build de escritorio y inventario de imports.** En curso.

- [x] Kit vendorizado en `third_party/androidrecomp`, con parches para compilar
      en Linux (ver abajo).
- [x] `libyw1_rom.so` (arm64): 27,259 funciones recuperadas por `.eh_frame`,
      100% de funciones e instrucciones lifteadas.
- [x] Contrato JNI: un solo native exportado,
      `Java_com_Level5_lxp_lxpNativeFunc_OnNativeFunc(int, Object, Object)`.
- [x] Inventario de imports con ventana virtual: **496 de 496 resueltos**.
      El propio kit resuelve GL por nombre contra el driver (necesita contexto);
      el resto lo cubren los shims de `port/shims/yw1_android_shims.cpp`.
- [ ] Shims que son solo "resuelto", no "funciona": EGL responde con
      identificadores y SDL lleva el contexto real; input devuelve cero (sin
      eventos); audio responde "no soportado" (sin sonido); sensores no existen.
- [ ] Input real (eventos de SDL → AInputQueue) y audio (OpenSLES → SDL_mixer
      o openal-soft).
- [x] Build del juego lifteado: 35,589 funciones lifteadas en 44 s (182 MB de C),
      compiladas con `arc_boot`. 7 funciones no lifteron y 38 instrucciones
      (formas vectoriales) siguen pendientes.
- [x] Arranque de constructores estáticos: **124 de 124 corren, 0 trapped,
      0 faulted** (`arc_boot --window --gl=3.0 --assets=...`).
- [x] Entrada nativa: `arc_boot --entry=raw:ANativeActivity_onCreate --args=act,0,0`
      llama a la entrada real con un `ANativeActivity` armado por el host
      (`raw:` y `act` se agregaron a `arc_boot`). Llega a `lxpAndroid_Startup`.
- [ ] Trap al inicializar: el stub de `std::__ndk1::mutex::lock` salta a
      `libc++_shared.so`, que está mapeada como imagen nativa, no lifteada. Un
      host x86 no puede ejecutarla. La corrección es lifitear también
      `libc++_shared.so` (el lifter y `arc_boot` soportan varias imágenes). No se
      reemplaza por `std::mutex` del host: el layout de libc++ que usa el juego
      no coincide con el del host.
- [x] `OnNativeFunc(0|1|2)` vuelve sin JNI tras el arranque; los ids del frame
      (`Call(2, ...)`) y de permisos (`Call(1, ...)`) ya están identificados.
- [ ] Frames: el bucle de Java (`lxpNativeActivity$Metronome.doFrame`) manda
      `Call(2, frameTime, refreshRate)` cada frame; los permisos mandan
      `Call(1, ...)`. Los dos van por `OnNativeFunc`, pero el renderer lo crea
      la entrada nativa, así que el bucle falla con "no OGLESRender to loop on".
- [ ] `libyw1_rom.so` como biblioteca compartida (`liblifted.so`) no enlaza: el
      kit se compila sin `-fPIC`. Solo afecta a la biblioteca; `arc_boot` funciona.
- [ ] Vita (32 bits): bloqueado por el modelo de punteros de 64 bits del kit.

## Datos del juego

Este repo **no contiene** el juego, su librería ni sus assets. Para correr el
workflow hace falta un dump legalmente obtenido, subido como zip y referenciado
en el secreto `YW1_DUMP_URL`. El zip debe tener `lib/arm64-v8a/`, y opcionalmente
`classes.dex` y `assets/`.

`dump/`, `assets/` y los binarios están en `.gitignore`.

## Parches al kit

Los cambios en `third_party/androidrecomp` son de dos tipos.

Compilación en Linux (el kit se escribió pensando en Windows):

- `runtime/shim_posix.cpp`: `strerror_r` usa la variante XSI mediante
  `strerror`, e incluye `<climits>` para `MB_LEN_MAX`.
- `runtime/shim_sys.cpp`: incluye `<poll.h>` fuera de Windows.

Puntos de extensión para el port:

- `runtime/shim.h` / `shim.cpp`: `ShimSetPortResolver`. Un port registra su
  resolver, que se consulta después de los resolvers del kit y antes de la
  tabla explícita y del CRT del host.
- `runtime/shim_asset.cpp`: la raíz de assets se toma de `ARC_ASSET_ROOT` al
  resolver, no en inicialización estática (ahí el `std::string` aún no existe).
- `CMakeLists.txt`: `ARC_PORT_SOURCES` enlaza los archivos del port en `arc_host`.

Los shims del port viven en `port/shims/yw1_android_shims.cpp`.

## Build local

```sh
cd third_party/androidrecomp
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build -j
python3 -I tools/selftest.py
scripts/fetch_dump.sh   # requiere YW1_DUMP_URL
build/arc_host dump/lib/arm64-v8a/libyw1_rom.so
```

## Herramientas de análisis del dex (`port/tools/`)

- `find_calls.py classes.dex`: lista los sitios de llamada a `lxpNativeFunc`.
- `dump_methods.py classes.dex <Clase->metodo>...`: vuelca el bytecode de
  métodos concretos, con constantes y llamadas.

Ambos usan androguard (`pip install androguard`).
