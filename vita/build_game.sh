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
#
# --single-screen <folder>: the Single Screen mod (GameBanana 766609). <folder> holds its
# "Yo-kai Watch USA.xdelta" and "Yo-kai Watch EUR.xdelta" (the mod's "2 - Delta Patch" folder). The
# copy is checked first: only an unmodified American or European copy has the mod applied, with
# xdelta3, to a new copy in rom/. The code is made from that copy, so the mod's code changes are
# in it, and rom/mod.txt tells the console to show one screen. The mod's copy is the one to put on
# the console beside the .suprx; the original is not changed.
set -euo pipefail

dump=""
work=""
mod_dir=""
while [ $# -gt 0 ]; do
    case "$1" in
        --single-screen) mod_dir=${2:?--single-screen needs the folder with the mod xdelta files}; shift 2 ;;
        -*) echo "unknown option $1" >&2; exit 2 ;;
        *) if [ -z "$dump" ]; then dump=$1; elif [ -z "$work" ]; then work=$1; else echo "too many arguments" >&2; exit 2; fi; shift ;;
    esac
done
dump=${dump:?usage: build_game.sh <dump.3ds> [work folder] [--single-screen <folder with the mod xdelta files>]}
work=${work:-"$HOME/clockwork-build"}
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
rom="$work/ykw1/rom"
mkdir -p "$rom"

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

if [ -n "$mod_dir" ]; then
    echo "== Single-screen mod: checking the copy"
    # the three SHA-1 that the mod's README gives for an unmodified cartridge copy, with no update
    sha=$(sha1sum "$dump" | awk '{print $1}')
    case "$sha" in
        4efd1e6cc434af8c20c7f262f06695e81396b08c) patch="$mod_dir/Yo-kai Watch USA.xdelta" ;;
        6968d76933d4092cde89748de5287eaa3e40e378) patch="$mod_dir/Yo-kai Watch EUR.xdelta" ;;
        *) echo "this copy isn't an unmodified American or European Yo-kai Watch 1 (SHA-1 $sha), so the mod can't be applied: use the copy without the update and without other mods" >&2; exit 1 ;;
    esac
    [ -f "$patch" ] || { echo "missing $patch" >&2; exit 1; }
    command -v xdelta3 >/dev/null || { echo "xdelta3 is needed to apply the mod: install it (sudo apt install xdelta3)" >&2; exit 1; }
    modded="$rom/$(basename "${dump%.*}")-single-screen.${dump##*.}"
    echo "== Applying $(basename "$patch") to a copy in $rom"
    xdelta3 -d -f -s "$dump" "$patch" "$modded"
    # the console reads the size the cartridge header declares (NCSD, 0x104, in 0x200-byte units), not the size of the original
    [ "$(dd if="$modded" bs=1 skip=256 count=4 2>/dev/null)" = "NCSD" ] || { echo "the patched copy has no NCSD header: it is not a 3DS image" >&2; exit 1; }
    declared=$(( $(od -An -t u4 -j 260 -N 4 "$modded" | tr -d ' ') * 512 ))
    actual=$(stat -c %s "$modded")
    # the mod's patch gives a trimmed image: the unused end is cut and the header keeps the full size. That is fine; a file longer than its header says is not
    [ "$actual" -le "$declared" ] || { echo "the patched copy is $actual bytes, more than its header declares ($declared): not a 3DS image" >&2; exit 1; }
    echo "the patched copy is $actual bytes; its header declares $declared (trimmed, as the mod's patch makes it)"
    dump=$modded
fi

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

cp "$build/$game.suprx" "$rom/$game.suprx"
if [ -n "$mod_dir" ]; then
    echo single-screen > "$rom/mod.txt"
else
    rm -f "$rom/mod.txt"
fi
cp "$build/clockwork.vpk" "$work/yokai-watch-1-vita.vpk"
echo "== The application (holds nothing of the game): $work/yokai-watch-1-vita.vpk"
echo "== The code of your version, for you alone: $rom/$game.suprx"
echo "   Both go to ux0:data/ykw1/rom/ on the console, with your dump beside them as <name>.3ds."
if [ -n "$mod_dir" ]; then
    echo "   With the mod, the copy to use is $dump (the .suprx was made from it), and rom/mod.txt goes too."
fi
