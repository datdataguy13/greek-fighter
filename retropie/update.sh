#!/bin/bash
# Installs the newest build of Greek Fighter if there is one. Cron runs it
# every 15 minutes once auto-updates are on (bash install.sh --auto-update).
# Every push to main that passes the tests replaces the "latest-build" release.
# Everything is in a function so bash has read it all before install.sh
# replaces this file.
main() {
  set -eu
  URL="${GF_UPDATE_URL:-https://github.com/datdataguy13/greek-fighter/releases/download/latest-build}"
  ZIP=greek-fighter-retropie.zip
  GAME_DIR="$HOME/RetroPie/roms/ports/greek-fighter"

  # One update at a time, and never while someone is playing.
  exec 9> "$GAME_DIR/.update.lock"
  flock -n 9 || exit 0
  if pgrep -x greek-fighter >/dev/null; then exit 0; fi

  # The checksum is a tiny file, so checking costs almost nothing.
  want=$(curl -fsSL --max-time 30 "$URL/$ZIP.sha256" | cut -d' ' -f1)
  [[ "$want" =~ ^[0-9a-f]{64}$ ]] || { echo "$(date '+%F %T') bad checksum file"; exit 1; }
  [ "$want" != "$(cat "$GAME_DIR/.installed-build" 2>/dev/null || true)" ] || exit 0

  tmp=$(mktemp -d "$HOME/.greek-fighter-update.XXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  echo "$(date '+%F %T') downloading build ${want:0:12}"
  curl -fsSL --max-time 1200 -o "$tmp/$ZIP" "$URL/$ZIP"
  if [ "$(sha256sum "$tmp/$ZIP" | cut -d' ' -f1)" != "$want" ]; then
    echo "$(date '+%F %T') download doesn't match its checksum; will try again"
    exit 1
  fi
  unzip -q "$tmp/$ZIP" -d "$tmp/new"

  # The download takes a while: someone may have started playing.
  if pgrep -x greek-fighter >/dev/null; then echo "game is running; will try again"; exit 0; fi
  bash "$tmp/new/install.sh" </dev/null
  echo "$want" > "$GAME_DIR/.installed-build"
  echo "$(date '+%F %T') installed build ${want:0:12}"
}
main "$@"
exit
