#!/bin/bash
# Builds the installer and publishes it. Run: bash scripts/release.sh
set -e; cd "$(dirname "$0")/.."; ./build.sh dmg
V=$(grep -o 'V=[0-9.]*' build.sh | head -1 | cut -c3-)
gh repo view hollowbit-dev/pause-anything >/dev/null 2>&1 || gh repo create hollowbit-dev/pause-anything --public --source . --remote origin --description "Pause any game on your Mac, even the ones you can't pause. Free." --homepage https://hollowbit.dev/pause-anything/
git push -u origin HEAD:main
gh release create "v$V" "dist/PauseAnything-$V-mac-arm64.dmg" "dist/PauseAnything-$V-mac-x64.dmg" --repo hollowbit-dev/pause-anything --title "Pause Anything $V" --notes "${NOTES:-Pause any game on your Mac with one key.}"
