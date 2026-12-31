#!/usr/bin/env bash
# Linux version of build_game.ps1, for GitHub Actions (vita.yml, the `game` job) or a Linux PC.
# It makes the code of one Yo-kai Watch 1 version from its decrypted dump, and that version's
# .suprx, which goes next to the dump on the console. Nothing is downloaded or uploaded here, and
# the dump is only read. Everything it writes goes in WORK, outside the repository.
#
#   vita/build_game.sh <dump.3ds> [work folder]
#
# The recompiler (tools/recomp, tools/ctrx) is built with cargo on this machine. The Vita's
# compiler is taken from $VITASDK if it is set; otherwise the vitasdk/vitasdk image is run with
# docker, with this repository mounted at the same path.
set -euo pipefail

dump=${1:?usage: build_game.sh <dump.3ds> [work folder]}
work=${2:-"$HOME/clockwork-build"}
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/.." && pwd)
image=${VITASDK_IMAGE:-vitasdk/vitasdk:latest}

dump=$(cd "$(dirname "$dump")" && pwd)/$(basename "$dump")
mkdir -p "$work"
work=$(cd "$work" && pwd)
# compiled objects, by content: a second build of the same dump reuses them (a cache in CI)
ccache=${CCACHE_DIR:-"$work/ccache"}
mkdir -p "$ccache"
ccache=$(cd "$ccache" && pwd)
export CCACHE_DIR="$ccache" CCACHE_MAXSIZE=${CCACHE_MAXSIZE:-3G}

# run a command where the Vita's toolchain is: here, or in the VitaSDK image
vita_run() {
    if [ -n "${VITASDK:-}" ]; then
        "$@"
    else
        docker run --rm -v "$repo:$repo" -v "$work:$work" -w "$work" -e HOME="$work" \
            -e CCACHE_DIR="$ccache" -e CCACHE_MAXSIZE="$CCACHE_MAXSIZE" "$image" bash -c \
            'command -v ninja >/dev/null && command -v ccache >/dev/null || { apt-get update -qq && apt-get install -y -qq ninja-build ccache >/dev/null; }; exec "$@"' _ "$@"
    fi
}

echo "== Building the recompiler"
export CARGO_TARGET_DIR="$work/tools"
cargo build --release --quiet --manifest-path "$repo/Cargo.toml"
bin="$CARGO_TARGET_DIR/release"

echo "== Reading the executable from $(basename "$dump")"
extracted="$work/extracted"
rm -rf "$extracted"
"$bin/ctrx" --code-only "$dump" "$extracted"
id=$(grep -E '^program id:' "$extracted/info.txt" | awk '{print $3}')
[ -n "$id" ] || { echo "no program id in $extracted/info.txt" >&2; exit 1; }

# which version it is, from Clockwork's own table of games
known=$(sed -nE "s/.*\{0x${id}, \"([^\"]*)\", \"[^\"]*\", \"([^\"]+)\".*/\1 \2/p" "$repo/runtime/src/frontend/games.h" | head -1)
[ -n "$known" ] || { echo "Program id $id isn't a game Clockwork knows (runtime/src/frontend/games.h)" >&2; exit 1; }
plays=${known%% *}
game=${known#* }
if [ "$plays" != "yw1" ]; then
    echo "warning: $plays isn't Yo-kai Watch 1: its code can be made, but the application doesn't play it" >&2
fi
echo "== Version: $game (program id 0x$id)"

generated="$work/generated-$game"
rm -rf "$generated"
echo "== Translating its code to C"
"$bin/recomp" emit "$extracted" "$generated"

echo "== Configuring"
build="$work/build-$game"
rm -rf "$build"
vita_run cmake -S "$repo/vita" -B "$build" -G Ninja \
    -DGAME="$game" -DGAME_PROGRAMS="0x$id" -DGENERATED_DIR="$generated" \
    -DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache

echo "== Compiling for the Vita"
vita_run ninja -C "$build" -j "$(nproc)"
echo "== The compiler cache, after this build"
vita_run ccache -s || true

rom="$work/ykw1/rom"
mkdir -p "$rom"
cp "$build/$game.suprx" "$rom/$game.suprx"
cp "$build/clockwork.vpk" "$work/yokai-watch-1-vita.vpk"
echo "== The application (holds nothing of the game): $work/yokai-watch-1-vita.vpk"
echo "== The code of your version, for you alone: $rom/$game.suprx"
echo "   Both go to ux0:data/ykw1/rom/ on the console, with your dump beside them as <name>.3ds."
