#!/bin/sh
# Builds the site into out/site: index.html, and app.html, the whole app on the made-up repos of view/sample.blood.
# Needs Blood 0.0.21, node, and rustc's linker.
set -eu
cd "$(dirname "$0")/.."
PATH="$HOME/.blood/bin:$PATH"
: "${BLOOD_WASM_LD:=$(command ls "$(rustc --print sysroot)"/lib/rustlib/*/bin/gcc-ld/wasm-ld | head -1)}"
export BLOOD_WASM_LD
mkdir -p out/site
blood pkg fetch
blood build shunt.web.open_surface --target wasm32-unknown-unknown --emit cdylib -o out/shunt.wasm
node page/bundle.mjs out/shunt.wasm out/site
cp docs/logo.svg docs/card.png out/site/
[ ! -f docs/film.mp4 ] || cp docs/film.mp4 docs/film.jpg out/site/
{ cat page/licences.txt; echo; cat LICENSE; echo; cat page/ui/LICENSE; echo; cat app/fonts/OpenMono-OFL.txt; echo; cat app/fonts/anton-OFL.txt; } > out/site/licences.txt
command ls -l out/site
