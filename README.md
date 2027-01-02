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
- [ ] Build del juego lifteado y primer frame en escritorio.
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
