#!/bin/sh
# Ghidra (headless) function lists for the recompiler: mafia2.exe -> re/decomp/functions.csv, the PhysX and APEX DLLs
# -> re/decomp/<image>/functions.csv (tools/ghidra/ExportFunctions.java). Skips lists that already exist.
# Analysis is deliberately sequential to keep memory use predictable on hosted macOS runners.
# Progress and diagnostics: build/ghidra/<image>.log
#   apple/export-functions.sh <game dir> <physx dir>
set -eu
cd "$(dirname "$0")/.."
ROOT=$(pwd)
GAME=${1:-$HOME/mafia2-re-data/game}
PHYSX=${2:-$HOME/mafia2-re-data/physx}
DATA=${MAFIA2RE_DATA:-$HOME/mafia2-re-data}
GHIDRA=${GHIDRA_HOME:-$(ls -d "$DATA"/tools/ghidra_*_PUBLIC 2>/dev/null | tail -1)}
export JAVA_HOME=${JAVA_HOME:-$DATA/tools/jdk/Contents/Home}
mkdir -p build/ghidra
one() {  # image, csv, memory
    [ -s "$2" ] && { echo "$(basename "$1"): already exported"; return 0; }
    mkdir -p "$(dirname "$2")" "build/ghidra/p_$(basename "$1")"
    start=$(date +%s)
    log="build/ghidra/$(basename "$1").log"
    if GHIDRA_HEADLESS_MAXMEM=$3 "$GHIDRA/support/analyzeHeadless" "build/ghidra/p_$(basename "$1")" m2 -import "$1" -overwrite \
        -scriptPath "$ROOT/tools/ghidra" -postScript ExportFunctions.java "$ROOT/$2" -deleteProject \
        > "$log" 2>&1; then
        if [ -s "$2" ]; then
            echo "$(basename "$1"): $(($(wc -l < "$2") - 1)) functions, $(( $(date +%s) - start ))s"
            return 0
        fi
        rc=1
        echo "$(basename "$1"): Ghidra exited successfully but produced no function CSV"
    else
        rc=$?
        echo "$(basename "$1"): Ghidra failed with exit code $rc"
    fi
    echo "--- Last 120 lines of $log ---"
    tail -n 120 "$log" || true
    return "$rc"
}
one "$GAME/pc/mafia2.exe" re/decomp/functions.csv 10G
for i in physxcore:PhysXCore_283 nxcooking:NxCooking_283 apex_release:APEX_release apex_clothing:APEX_Clothing \
         apex_destructible:APEX_Destructible apex_emitter:APEX_Emitter apex_iofx:APEX_IOFX apex_particles:APEX_Particles; do
    one "$PHYSX/${i#*:}.dll" "re/decomp/${i%%:*}/functions.csv" 3G
done
echo "export done"
