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
# No imprimimos la URL: es un secreto.
curl --fail --location --silent --show-error "$YW1_DUMP_URL" -o dump/dump.zip

# Un zip empieza con "PK". Si no, la URL apunta a una página (HTML, login o
# vista previa) y no a la descarga directa del archivo.
if [ "$(head -c 2 dump/dump.zip)" != "PK" ]; then
  echo "YW1_DUMP_URL no entrega un zip directo: $(wc -c < dump/dump.zip) bytes, primeros bytes:" >&2
  head -c 120 dump/dump.zip | tr -c '[:print:]\n' '.' >&2
  echo >&2
  echo "Usa un enlace de descarga directa al .zip (por ejemplo, un asset de release)." >&2
  exit 2
fi

unzip -q -o dump/dump.zip -d dump
rm -f dump/dump.zip

if [ ! -f dump/lib/arm64-v8a/libyw1_rom.so ]; then
  echo "El dump no contiene lib/arm64-v8a/libyw1_rom.so" >&2
  find dump -maxdepth 3 | head -50 >&2
  exit 1
fi
echo "Dump listo en dump/"
