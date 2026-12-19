# OpenTTD: Sidikulous Arcade web build

A modified version of [OpenTTD](https://github.com/OpenTTD/OpenTTD) (GPL-2.0-only, see `COPYING.md`; authors in
`CREDITS.md`), built with its official Emscripten target (`os/emscripten/`). Played on Sidikulous Arcade at
https://arcade.sidikulous.com/play/openttd/. Not affiliated with or endorsed by the OpenTTD team.

Bundled base sets (unmodified, in the preloaded `/baseset`; licence and readme files in `licences/`):
- OpenGFX 8.0 (graphics): GPL-2.0, OpenGFX authors.
- OpenSFX 1.0.3 (sounds): sounds CC-BY-SA-3.0, other files GPL-2.0+/CDDL-1.1, OpenSFX authors.
- OpenMSX 0.4.2 (music): GPL-2.0, OpenMSX authors. (The web build has no MIDI driver, so music is silent.)

## Changes (branch `sidikulous`)
- `src/network/network.cpp`: on Emscripten, `_network_available = false`. Single player only: no game
  coordinator / server list, no content service (BaNaNaS) downloads, no base-set bootstrap download. The game's own
  "network unavailable" messages explain the greyed-out Multiplayer and Online Content buttons.
- `src/network/network_survey.h`, `src/openttd.cpp`: on Emscripten the opt-in survey is impossible and never asked.
- `os/emscripten/pre.js`: removed the bananas-server.openttd.org WebSocket mapping.
- `os/emscripten/shell.html`: title, `robots: noindex`, canonical URL, empty favicon, the bridge script.
- `sidikulous/build-web.sh`: Docker-free build (see below); bundles the three base sets; assembles `output/`.
- `sidikulous/sidikulous-bridge.js` (MIT, ours): when framed by a same-origin page, posts
  `{source:'openttd', type:'playtime', seconds:60}` to `window.parent` per 60 s of active, visible play. Nothing else.

Saves, settings and high scores live in IDBFS (`/home/web_user/.openttd`, IndexedDB), synced on save.
No threads, no SharedArrayBuffer, no COOP/COEP needed.

## Build
Emscripten 6.0.1 (as upstream CI and `os/emscripten/Dockerfile`), cmake, ninja. No native compiler is needed: the
host tools (strgen, settingsgen) are built with Emscripten and run under Node through wrapper scripts.

    source <emsdk>/emsdk_env.sh
    cp os/emscripten/ports/liblzma.py $EMSDK/upstream/emscripten/tools/ports/contrib/
    # opengfx-8.0.tar, opensfx-1.0.3.tar, openmsx-0.4.2.tar from https://cdn.openttd.org/{opengfx,opensfx,openmsx}-releases/
    BASESETS=/path/to/tars JOBS=2 sidikulous/build-web.sh     # output in output/ (fully static)
