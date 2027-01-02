#!/usr/bin/env bash
# Descarga el dump de Yo-kai Watch 1 desde la URL del secreto YW1_DUMP_URL y lo
# extrae en dump/. El zip debe contener, como mínimo:
#   lib/arm64-v8a/*.so   (libyw1_rom.so y libc++_shared.so)
# y opcionalmente classes.dex y assets/.
set -euo pipefail

if [ -z "${YW1_DUMP_URL:-}" ]; then
  echo "YW1_DUMP_URL no está definido; no hay dump que descargar." >&2
  exit 1
fi

mkdir -p dump
curl --fail --location --silent --show-error "$YW1_DUMP_URL" -o dump/dump.zip
unzip -q -o dump/dump.zip -d dump
rm -f dump/dump.zip

if [ ! -f dump/lib/arm64-v8a/libyw1_rom.so ]; then
  echo "El dump no contiene lib/arm64-v8a/libyw1_rom.so" >&2
  find dump -maxdepth 3 | head -50 >&2
  exit 1
fi
echo "Dump listo en dump/"
