#!/bin/bash
# Installs Greek Fighter as a RetroPie port. Run it on the Pi from the folder
# you unzipped greek-fighter-retropie.zip into:
#   bash install.sh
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
cp "$BIN" "$GAME_DIR/greek-fighter"
chmod +x "$GAME_DIR/greek-fighter"

# Godot needs an X server; RetroPie boots straight to the console, so the
# launcher starts a bare one just for the game. xrandr sets the resolution.
if ! command -v xinit >/dev/null 2>&1 || ! command -v xrandr >/dev/null 2>&1; then
  echo "Installing a minimal X server (needed once)..."
  sudo apt-get update
  sudo apt-get install -y --no-install-recommends xserver-xorg xinit x11-xserver-utils
fi

# What X runs: drop to 720p (the size the game is drawn at, so the Pi draws
# no extra pixels; a Pi 4 can't keep up at 4K or 1080p), then start the
# game. No .sh extension, so EmulationStation doesn't list it as a second game.
cat > "$GAME_DIR/session" <<'SESSION'
#!/bin/bash
xrandr -s 1280x720 2>/dev/null || true
# OpenGL ES 3 is the Pi's native GPU API; --fullscreen fills the TV;
# --print-fps writes the frame rate to the log once a second.
"$(dirname "$0")/greek-fighter" --fullscreen --rendering-driver opengl3_es --print-fps
echo "Game exit code: $?"
SESSION
chmod +x "$GAME_DIR/session"

# The launcher EmulationStation lists. Everything the game prints goes to
# ~/greek-fighter.log, to look at if it ever crashes.
cat > "$HOME/RetroPie/roms/ports/Greek Fighter.sh" <<LAUNCH
#!/bin/bash
xinit "$GAME_DIR/session" -- :0 -nocursor vt\$(fgconsole 2>/dev/null || echo 1) > "\$HOME/greek-fighter.log" 2>&1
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

echo "Installed. Restart EmulationStation and look under Ports for 'Greek Fighter'."
