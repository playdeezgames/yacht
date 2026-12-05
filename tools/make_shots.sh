#!/usr/bin/env bash
# assets/screenshots/*.png from the real web build: headless Chrome driven by tools/shoot.mjs.
# The dice are random, so every run gives different pictures.
set -euo pipefail
cd "$(dirname "$0")/.."
tools/build.sh >/dev/null
PORT=8736
python3 -m http.server -d build/web $PORT >/dev/null 2>&1 &
SERVER=$!
trap 'kill $SERVER' EXIT
sleep 1
mkdir -p assets/screenshots
URL="http://localhost:$PORT/"
node tools/shoot.mjs "$URL" assets/screenshots/01-title.png ""
node tools/shoot.mjs "$URL" assets/screenshots/02-rolling.png "Enter,wait,Digit2,Digit4"
node tools/shoot.mjs "$URL" assets/screenshots/03-scoring.png "Enter,wait,KeyS,ArrowDown,ArrowDown,ArrowDown"
node tools/shoot.mjs "$URL" assets/screenshots/04-help.png "KeyH"
