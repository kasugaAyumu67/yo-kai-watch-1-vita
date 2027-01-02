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
- [ ] Inventario de imports en CI (153 pendientes en el último análisis local).
- [ ] Shim de gráficos (EGL/GLESv3), audio (OpenSLES), sensores y input (AInput).
- [ ] Build del juego lifteado y primer frame en escritorio.
- [ ] Vita (32 bits): bloqueado por el modelo de punteros de 64 bits del kit.

## Datos del juego

Este repo **no contiene** el juego, su librería ni sus assets. Para correr el
workflow hace falta un dump legalmente obtenido, subido como zip y referenciado
en el secreto `YW1_DUMP_URL`. El zip debe tener `lib/arm64-v8a/`, y opcionalmente
`classes.dex` y `assets/`.

`dump/`, `assets/` y los binarios están en `.gitignore`.

## Parches al kit

Los cambios en `third_party/androidrecomp` solo arreglan compilación en Linux
(el kit se escribió pensando en Windows):

- `runtime/shim_posix.cpp`: `strerror_r` usa la variante XSI mediante
  `strerror`, e incluye `<climits>` para `MB_LEN_MAX`.
- `runtime/shim_sys.cpp`: incluye `<poll.h>` fuera de Windows.

## Build local

```sh
cd third_party/androidrecomp
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build -j
python3 -I tools/selftest.py
scripts/fetch_dump.sh   # requiere YW1_DUMP_URL
build/arc_host dump/lib/arm64-v8a/libyw1_rom.so
```
