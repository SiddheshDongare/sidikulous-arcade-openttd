#!/usr/bin/env bash
# Sidikulous Arcade static web build of OpenTTD (no Docker, no native compiler, no GNU make on the build box).
# Follows os/emscripten/README.md, with two differences:
#  - the host tools (strgen, settingsgen) are themselves built with Emscripten and run under Node
#    (-sNODERAWFS), through small wrapper scripts, because the build box has no native C++ compiler;
#  - OpenGFX 8.0, OpenSFX 1.0.3 and OpenMSX 0.4.2 are bundled into the preloaded baseset, so the game
#    never bootstraps (downloads) base graphics at runtime.
# Needs: emsdk 6.0.1 activated (same as upstream CI), with os/emscripten/ports/liblzma.py copied to
#        $EMSDK/upstream/emscripten/tools/ports/contrib/; cmake + ninja; BASESETS=<dir with the 3 .tar files>.
set -euo pipefail
cd "$(dirname "$0")/.."
JOBS=${JOBS:-2}
: "${BASESETS:?set BASESETS to a dir holding opengfx-8.0.tar opensfx-1.0.3.tar openmsx-0.4.2.tar}"
NODE=$(command -v node)

# 1. Host tools, as wasm + Node.
mkdir -p build-host
(cd build-host && emcmake cmake .. -G Ninja -DOPTION_TOOLS_ONLY=ON -DCMAKE_BUILD_TYPE=Release \
   -DCMAKE_CXX_FLAGS="-fexceptions" \
   -DCMAKE_EXE_LINKER_FLAGS="-fexceptions -sNODERAWFS=1 -sALLOW_MEMORY_GROWTH=1 -sEXIT_RUNTIME=1" \
 && ninja -j"$JOBS" tools)
for t in strgen settingsgen; do
  w="$PWD/build-host/$t-node"
  js="$PWD/build-host/src/$t/$t.js"; [ -f "$js" ]
  printf '#!/bin/sh\nexec "%s" "%s" "$@"\n' "$NODE" "$js" > "$w"; chmod +x "$w"
  sed -i "s#IMPORTED_LOCATION_RELEASE \"[^\"]*\"#IMPORTED_LOCATION_RELEASE \"$w\"#" "build-host/$t.cmake"
  grep -q "$w" "build-host/$t.cmake"
done

# 2. The game.
mkdir -p build/baseset
for t in opengfx-8.0 opensfx-1.0.3 openmsx-0.4.2; do cp "$BASESETS/$t.tar" build/baseset/; done
(cd build && emcmake cmake .. -G Ninja -DHOST_BINARY_DIR=../build-host -DCMAKE_BUILD_TYPE=Release -DOPTION_USE_ASSERTS=OFF \
 && ninja -j"$JOBS" openttd)

# 3. Static output.
rm -rf output; mkdir -p output/licences
cp build/openttd.html output/index.html
cp build/openttd.js build/openttd.wasm build/openttd.data output/
cp sidikulous/sidikulous-bridge.js SIDIKULOUS.md COPYING.md CREDITS.md output/
for t in opengfx-8.0 opensfx-1.0.3 openmsx-0.4.2; do
  for f in license.txt readme.txt; do tar xOf "$BASESETS/$t.tar" "$t/$f" > "output/licences/${t%%-*}-$f"; done
done
echo "built: output/"
