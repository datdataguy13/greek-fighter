#!/bin/bash
# Installs Greek Fighter as a RetroPie port. Run it on the Pi from the folder
# you unzipped greek-fighter-retropie.zip into:
#   bash install.sh                 install or update once
#   bash install.sh --auto-update   the same, and keep it up to date from now on
#   bash install.sh --no-auto-update   the same, and stop updating by itself
# Then restart EmulationStation; the game is under Ports.
set -e
cd "$(dirname "$0")"

case "$(uname -m)" in
  aarch64) BIN=greek-fighter.arm64 ;;
  armv7l|armv6l)
    BIN=greek-fighter.arm32
    echo "Warning: this is a 32-bit system. Older 32-bit RetroPie images (Raspbian"
    echo "Buster) have graphics drivers too old for this game, and it is known to"
    echo "crash there. A 64-bit Raspberry Pi OS with RetroPie on top works best."
    ;;
  *) echo "This doesn't look like a Raspberry Pi (uname -m = $(uname -m))."; exit 1 ;;
esac

GAME_DIR="$HOME/RetroPie/roms/ports/greek-fighter"
mkdir -p "$GAME_DIR"
# Copy beside the old files, then swap, so a power cut can't leave half a game.
cp "$BIN" "$GAME_DIR/.greek-fighter.new"
chmod +x "$GAME_DIR/.greek-fighter.new"
mv -f "$GAME_DIR/.greek-fighter.new" "$GAME_DIR/greek-fighter"
# No .sh extension, so EmulationStation doesn't list the updater as a game.
cp update.sh "$GAME_DIR/.update.new"
chmod +x "$GAME_DIR/.update.new"
mv -f "$GAME_DIR/.update.new" "$GAME_DIR/update"

# Godot needs an X server; RetroPie boots straight to the console, so the
# launcher starts a bare one just for the game. xrandr sets the resolution.
if ! command -v xinit >/dev/null 2>&1 || ! command -v xrandr >/dev/null 2>&1; then
  echo "Installing a minimal X server (needed once)..."
  sudo apt-get update
  sudo apt-get install -y --no-install-recommends xserver-xorg xinit x11-xserver-utils
fi

# What X runs: drop to 720p (the size the game is drawn at, so the Pi draws
# no extra pixels; a Pi 4 can't keep up at 4K or 1080p), then start the game
# with the crash monitor beside it. No .sh extension, so EmulationStation
# doesn't list it as a second game.
cat > "$GAME_DIR/session" <<'SESSION'
#!/bin/bash
xrandr -s 1280x720 2>/dev/null || true
# X blanks the screen after 10 minutes without keyboard or mouse input, and
# a gamepad doesn't count. With the screen off X lets the game draw only one
# frame a second, so it looks exactly like a freeze. Never blank during play.
xset s off s noblank -dpms 2>/dev/null || true
"$(dirname "$0")/monitor" &
MON=$!
# OpenGL ES 3 is the Pi's native GPU API; --fullscreen fills the TV;
# --print-fps writes the frame rate to the log once a second.
"$(dirname "$0")/greek-fighter" --fullscreen --rendering-driver opengl3_es --print-fps
echo "Game exit code: $?"
kill $MON 2>/dev/null
sync
SESSION
chmod +x "$GAME_DIR/session"

# The crash monitor. Every 5 seconds it notes the time, temperature, clock
# speeds, power and throttling flags, memory and any new kernel messages,
# then flushes everything to the SD card. If the Pi freezes or loses power,
# the log still shows what was happening up to the last few seconds (without
# the sync, the last minutes of every log are lost along with the freeze).
cat > "$GAME_DIR/monitor" <<'MONITOR'
#!/bin/bash
mhz() { echo $(( $(vcgencmd measure_clock "$1" | cut -d= -f2) / 1000000 )); }
seen=$(dmesg | wc -l)
echo "[mon] $(uname -r); $(vcgencmd get_config arm_freq) $(vcgencmd get_config gpu_freq) $(vcgencmd get_config over_voltage)"
while true; do
  echo "[mon $(date +%T)] temp=$(vcgencmd measure_temp | cut -d= -f2)" \
    "throttled=$(vcgencmd get_throttled | cut -d= -f2)" \
    "arm=$(mhz arm)MHz gpu=$(mhz v3d)MHz core=$(vcgencmd measure_volts core | cut -d= -f2)" \
    "load=$(cut -d' ' -f1 /proc/loadavg)" \
    "free=$(awk '/MemAvailable/ {print int($2 / 1024)}' /proc/meminfo)MB" \
    "game=$(ps -o rss= -C greek-fighter | awk '{print int($1 / 1024)}')MB"
  now=$(dmesg | wc -l)
  if [ "$now" -gt "$seen" ]; then
    dmesg | tail -n +$((seen + 1)) | sed 's/^/[kernel] /'
    seen=$now
  fi
  sync
  sleep 5
done
MONITOR
chmod +x "$GAME_DIR/monitor"

# The launcher EmulationStation lists. Each run gets its own log in
# ~/greek-fighter-logs (the last 15 are kept), and ~/greek-fighter.log always
# points at the newest, to look at if the game ever crashes.
cat > "$HOME/RetroPie/roms/ports/Greek Fighter.sh" <<LAUNCH
#!/bin/bash
LOGS="\$HOME/greek-fighter-logs"
mkdir -p "\$LOGS"
LOG="\$LOGS/\$(date +%Y-%m-%d_%H-%M-%S).log"
ls -1t "\$LOGS"/*.log 2>/dev/null | tail -n +15 | xargs -r rm -f
rm -f "\$HOME/greek-fighter.log"
ln -s "\$LOG" "\$HOME/greek-fighter.log"
xinit "$GAME_DIR/session" -- :0 -nocursor vt\$(fgconsole 2>/dev/null || echo 1) >> "\$LOG" 2>&1
LAUNCH
chmod +x "$HOME/RetroPie/roms/ports/Greek Fighter.sh"

# EmulationStation only shows Ports if its system list has an entry for it,
# and RetroPie only adds one when a port is installed through its own setup.
# Add it to the global list (where RetroPie adds every system it installs),
# never to a personal copy in ~/.emulationstation: when that copy exists ES
# reads only it, so systems installed later (Saturn, say) would never appear.
# If a personal copy is already in use, add the entry there as well.
SYS_CFG=/etc/emulationstation/es_systems.cfg
USER_CFG="$HOME/.emulationstation/es_systems.cfg"
PORTS="  <system>\n    <name>ports</name>\n    <fullname>Ports</fullname>\n    <path>$HOME/RetroPie/roms/ports</path>\n    <extension>.sh .SH</extension>\n    <command>bash %ROM%</command>\n    <platform>pc</platform>\n    <theme>ports</theme>\n  </system>\n</systemList>"
if [ ! -f "$SYS_CFG" ]; then
  echo "Couldn't find EmulationStation's system list; if Ports doesn't show up, ask for help."
elif ! grep -q '<name>ports</name>' "$SYS_CFG"; then
  echo "Adding Ports to EmulationStation (this may ask for your password)..."
  sudo sed -i "s#</systemList>#$PORTS#" "$SYS_CFG"
fi
if [ -f "$USER_CFG" ] && ! grep -q '<name>ports</name>' "$USER_CFG"; then
  sed -i "s#</systemList>#$PORTS#" "$USER_CFG"
fi

# Auto-updates are a line in this user's crontab; other lines are kept.
case "${1:-}" in
  --auto-update|--no-auto-update)
    JOBS=$(crontab -l 2>/dev/null | grep -vF "$GAME_DIR/update" || true)
    if [ "$1" = --auto-update ]; then
      JOBS="${JOBS:+$JOBS
}*/15 * * * * nice -n 19 $GAME_DIR/update >> $HOME/greek-fighter-update.log 2>&1"
      echo "Auto-updates are on (log: ~/greek-fighter-update.log)."
    else
      echo "Auto-updates are off."
    fi
    printf '%s\n' "$JOBS" | crontab -
    ;;
esac

echo "Installed. Restart EmulationStation and look under Ports for 'Greek Fighter'."
