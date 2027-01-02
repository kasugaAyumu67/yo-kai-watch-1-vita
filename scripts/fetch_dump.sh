#!/usr/bin/env bash
# Descarga los archivos del port Android de Yo-kai Watch 1 desde sus secretos de
# URL y los deja en dump/ con la estructura que espera el workflow:
#
#   YW1_ROM_SO_URL  -> dump/lib/arm64-v8a/libyw1_rom.so   (obligatorio)
#   YW1_CXX_SO_URL  -> dump/lib/arm64-v8a/libc++_shared.so (opcional)
#   YW1_DEX_URL     -> dump/classes.dex                    (opcional)
#
# Cada URL debe ser una descarga directa del archivo. No se imprimen las URLs.
set -euo pipefail

# fetch <url> <destino> <magia> <etiqueta>
# La magia es el inicio en bytes esperado: ELF para los .so, "dex\n" para el dex.
fetch() {
  local url="$1" dest="$2" magic="$3" label="$4"
  mkdir -p "$(dirname "$dest")"
  curl --fail --location --silent --show-error "$url" -o "$dest"
  local head
  head="$(head -c "${#magic}" "$dest" | od -An -c | tr -d ' ')"
  local want
  want="$(printf '%s' "$magic" | od -An -c | tr -d ' ')"
  if [ "$head" != "$want" ]; then
    echo "$label: la URL no entrega el archivo esperado ($(wc -c < "$dest") bytes)." >&2
    echo "Usa una descarga directa del archivo, no una página que lo contenga." >&2
    rm -f "$dest"
    exit 2
  fi
  echo "$label listo: $dest"
}

if [ -z "${YW1_ROM_SO_URL:-}" ]; then
  echo "YW1_ROM_SO_URL no está definido; no hay librería que analizar." >&2
  exit 1
fi

fetch "$YW1_ROM_SO_URL" dump/lib/arm64-v8a/libyw1_rom.so $'\x7fELF' "libyw1_rom.so"

if [ -n "${YW1_CXX_SO_URL:-}" ]; then
  fetch "$YW1_CXX_SO_URL" dump/lib/arm64-v8a/libc++_shared.so $'\x7fELF' "libc++_shared.so"
fi

# classes.dex es opcional: el inventario de imports no lo usa, y el contrato JNI
# ya está registrado en el repo. Si su URL falla (por ejemplo, una página de
# confirmación de Google Drive), se avisa y el proceso sigue.
if [ -n "${YW1_DEX_URL:-}" ]; then
  if ! ( fetch "$YW1_DEX_URL" dump/classes.dex "dex"$'\n' "classes.dex" ); then
    echo "::warning::YW1_DEX_URL no entregó classes.dex; se continúa sin él." >&2
  fi
fi

echo "Dump listo en dump/"
