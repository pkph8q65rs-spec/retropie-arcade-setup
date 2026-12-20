#!/usr/bin/env bash
set -euo pipefail

# setup.sh: Installer for RetroPie on DietPi (Pi 400 target).
# Usage: bash setup.sh
# Run as root on DietPi. No ROMs/BIOS are installed. You must add your own.
# External drive must be mounted at /media/roms, /media/roms2, /media/extra before running.

REPO_URL="https://github.com/pkph8q65rs-spec/retropie-arcade-setup.git"
INSTALL_DIR="/root/retropie-arcade-setup"
RETROPIE_SETUP_DIR="/root/RetroPie-Setup"

PI_USER="pi"
PI_HOME="/home/pi"
RETROPIE_DIR="$PI_HOME/RetroPie"

ROMS_DIR="/media/roms"
ROMS2_DIR="/media/roms2"
EXTRA_DIR="/media/extra"

# Optional EmulationStation interface defaults (applied for pi user).
# Set CUSTOM_UI_ENABLED=0 to skip these UI customizations.
CUSTOM_UI_ENABLED="${CUSTOM_UI_ENABLED:-1}"
CUSTOM_ES_THEME="${CUSTOM_ES_THEME:-carbon}"
CUSTOM_ES_TRANSITION_STYLE="${CUSTOM_ES_TRANSITION_STYLE:-fade}"
CUSTOM_ES_SCREENSAVER_STYLE="${CUSTOM_ES_SCREENSAVER_STYLE:-dim}"
CUSTOM_ES_UI_MODE="${CUSTOM_ES_UI_MODE:-full}"

log() { echo "[setup] $*"; }

check_drive() {
  local mount
  for mount in "$ROMS_DIR" "$ROMS2_DIR" "$EXTRA_DIR"; do
    mountpoint -q "$mount" || { echo "Mount $mount before setup." >&2; exit 1; }
  done
}

ensure_pi_user() {
  if ! id "$PI_USER" >/dev/null 2>&1; then
    log "Creating user '$PI_USER'..."
    useradd -m -s /bin/bash -G audio,video,input,plugdev,games "$PI_USER"

  else
    log "User '$PI_USER' already exists."
  fi
}

ensure_packages() {
  log "Updating apt and installing prerequisites..."
  apt update
  apt install -y git dialog samba samba-common-bin python3
}

clone_repo() {
  if [ -d "$INSTALL_DIR/.git" ]; then
    log "Repo exists at $INSTALL_DIR; pulling latest..."
    git -C "$INSTALL_DIR" pull --ff-only
  else
    log "Cloning repo to $INSTALL_DIR..."
    git clone "$REPO_URL" "$INSTALL_DIR"
  fi
}

install_retropie_setup() {
  if [ -d "$RETROPIE_SETUP_DIR" ]; then
    log "RetroPie-Setup exists; updating..."
    git -C "$RETROPIE_SETUP_DIR" pull --ff-only
  else
    log "Cloning RetroPie-Setup..."
    git clone --depth=1 https://github.com/RetroPie/RetroPie-Setup.git "$RETROPIE_SETUP_DIR"
  fi
}

create_dirs() {
  log "Creating ROM/BIOS folders on external drive..."
  local dirs=(
    "$ROMS_DIR/3do"
    "$ROMS_DIR/amiga"
    "$ROMS_DIR/amiga600"
    "$ROMS_DIR/amiga1200"
    "$ROMS_DIR/amstradcpc"
    "$ROMS_DIR/apple2"
    "$ROMS_DIR/apple2gs"
    "$ROMS_DIR/arcade"
    "$ROMS_DIR/atari800"
    "$ROMS_DIR/atari2600"
    "$ROMS_DIR/atari5200"
    "$ROMS_DIR/atari7800"
    "$ROMS_DIR/atarijaguar"
    "$ROMS_DIR/atarilynx"
    "$ROMS_DIR/atarist"
    "$ROMS_DIR/c64"
    "$ROMS_DIR/cavestory"
    "$ROMS_DIR/coleco"
    "$ROMS_DIR/daphne"
    "$ROMS_DIR/dreamcast"
    "$ROMS_DIR/famicom"
    "$ROMS_DIR/fba"
    "$ROMS_DIR/fds"
    "$ROMS_DIR/gamegear"
    "$ROMS_DIR/gb"
    "$ROMS_DIR/gba"
    "$ROMS_DIR/gbc"
    "$ROMS_DIR/genesis"
    "$ROMS_DIR/intellivision"
    "$ROMS_DIR/mame-advmame"
    "$ROMS_DIR/mame-libretro"
    "$ROMS_DIR/mame-mame4all"
    "$ROMS_DIR/mastersystem"
    "$ROMS_DIR/megadrive"
    "$ROMS_DIR/megadrive-japan"
    "$ROMS_DIR/msx"
    "$ROMS_DIR/msx2"
    "$ROMS_DIR/n64"
    "$ROMS_DIR/n64dd"
    "$ROMS_DIR/nds"
    "$ROMS_DIR/neogeo"
    "$ROMS_DIR/neogeocd"
    "$ROMS_DIR/nes"
    "$ROMS_DIR/ngp"
    "$ROMS_DIR/ngpc"
    "$ROMS_DIR/odyssey2"
    "$ROMS_DIR/openbor"
    "$ROMS_DIR/pc"
    "$ROMS_DIR/pc88"
    "$ROMS_DIR/pc98"
    "$ROMS_DIR/pcengine"
    "$ROMS_DIR/pcenginecd"
    "$ROMS_DIR/pcfx"
    "$ROMS_DIR/pico8"
    "$ROMS_DIR/pokemini"
    "$ROMS_DIR/ports"
    "$ROMS_DIR/ports/doom"
    "$ROMS_DIR/psp"
    "$ROMS_DIR/psx"
    "$ROMS_DIR/residualvm"
    "$ROMS_DIR/satellaview"
    "$ROMS_DIR/saturn"
    "$ROMS_DIR/scummvm"
    "$ROMS_DIR/sega32x"
    "$ROMS_DIR/segacd"
    "$ROMS_DIR/sg-1000"
    "$ROMS_DIR/snes"
    "$ROMS_DIR/snesmsu1"
    "$ROMS_DIR/sufami"
    "$ROMS_DIR/supergrafx"
    "$ROMS_DIR/tg16"
    "$ROMS_DIR/tg-cd"
    "$ROMS_DIR/vectrex"
    "$ROMS_DIR/videopac"
    "$ROMS_DIR/virtualboy"
    "$ROMS_DIR/wonderswan"
    "$ROMS_DIR/wonderswancolor"
    "$ROMS_DIR/x68000"
    "$ROMS_DIR/zmachine"
    "$ROMS_DIR/zxspectrum"
    "$ROMS2_DIR/gamecube"
    "$ROMS2_DIR/wii"
    "$ROMS2_DIR/ps2"
    "$ROMS2_DIR/xbox"
  )
  mkdir -p "${dirs[@]}"
  runuser -u "$PI_USER" -- mkdir -p "$RETROPIE_DIR/BIOS"


  local system dir
  for dir in "$ROMS_DIR" "$ROMS2_DIR" "$EXTRA_DIR" "${dirs[@]}"; do
    [[ -d "$dir" && ! -L "$dir" ]] || continue
    if ! runuser -u "$PI_USER" -- test -w "$dir"; then
      chown "$PI_USER:$PI_USER" "$dir"
      runuser -u "$PI_USER" -- test -w "$dir" || { echo "Check write permissions on $dir" >&2; exit 1; }
    fi
  done
  for system in gamecube wii ps2 xbox; do
    link_dir "$ROMS2_DIR/$system" "$ROMS_DIR/$system"
  done
  link_dir "$ROMS_DIR" "$RETROPIE_DIR/roms"
}

link_dir() {
  local target=$1 dest=$2
  if [[ -L "$dest" ]]; then
    [[ "$(readlink "$dest")" != "$target" ]] || return 0
    unlink "$dest"
  elif [[ -e "$dest" ]]; then
    if [[ "$dest" != "$RETROPIE_DIR/roms" || -e "$dest.bak" || -L "$dest.bak" ]]; then
      echo "Move existing $dest aside before linking to $target." >&2
      exit 1
    fi
    mv "$dest" "$dest.bak"
  fi
  ln -s "$target" "$dest"
}

render_samba() {
  python3 - "$1" "$PI_USER" "$ROMS_DIR" "$ROMS2_DIR" "$EXTRA_DIR" <<'PY'
import re
import sys
from pathlib import Path

conf, user, *dirs = sys.argv[1:]
text = Path(conf).read_text()
sections = re.split(r"(?m)(?=^[ \t]*\[)", text)
for directory in dirs:
    name = Path(directory).name
    default = f"""[{name}]
path = {directory}
valid users = {user}
guest ok = no
read only = no
create mask = 0644
directory mask = 0755
"""
    header = re.compile(r"^\s*\[\s*" + re.escape(name) + r"\s*\]", re.I)
    matches = [part for part in sections if header.match(part)]
    if not matches:
        text += ("" if text.endswith("\n") else "\n") + default
    elif len(matches) != 1 or matches[0].strip() != default.strip():
        sys.exit(f"Review conflicting [{name}] in {conf}. Samba configuration unchanged.")
sys.stdout.write(text)
PY
}

setup_samba() (
  local conf=/etc/samba/smb.conf tmp
  tmp=$(mktemp "$conf.XXXXXX")
  trap 'rm -f "$tmp"' EXIT
  render_samba "$conf" > "$tmp"
  testparm -s "$tmp" >/dev/null
  if ! pdbedit -L -u "$PI_USER" >/dev/null 2>&1; then
    log "Choose a Samba password for $PI_USER."
    smbpasswd -a "$PI_USER"
  fi
  if ! cmp -s "$tmp" "$conf"; then
    cp -p "$conf" "$conf.bak"
    cat "$tmp" > "$conf"
  fi
  systemctl enable smbd
  systemctl restart smbd
)

setup_autologin() {
  log "Setting up auto-login for $PI_USER..."
  mkdir -p /etc/systemd/system/getty@tty1.service.d
  cat > /etc/systemd/system/getty@tty1.service.d/autologin.conf << EOF
[Service]
ExecStart=
ExecStart=-/sbin/agetty --autologin $PI_USER --noclear %I \$TERM
EOF
}

setup_autostart_es() {
  log "Setting up auto-start EmulationStation for $PI_USER..."

  runuser -u "$PI_USER" -- bash -s -- "$PI_HOME" <<'PROFILE'
set -eu
profile="$1/.bash_profile"
for name in .bash_profile .bash_login .profile; do
  if [ -f "$1/$name" ]; then
    profile="$1/$name"
    break
  fi
done
if [ -f "$profile" ]; then
  # Also recognize the previous installer's unmarked launch command.
  if grep -Eq '^[[:space:]]*(exec +)?emulationstation[[:space:]]*$' "$profile"; then
    exit 0
  fi
  if [ ! -e "$profile.pre-retropie" ]; then
    cp -p "$profile" "$profile.pre-retropie"
  fi
fi
cat >> "$profile" <<'BLOCK'

# RetroPie EmulationStation on tty1
if [ -z "${SSH_CONNECTION:-}" ] && [ "$(tty)" = "/dev/tty1" ] && command -v emulationstation >/dev/null 2>&1; then
  emulationstation
fi
BLOCK
PROFILE
  systemctl daemon-reload
}

setup_custom_interface() {
  if [ "$CUSTOM_UI_ENABLED" != "1" ]; then
    log "Custom interface disabled (CUSTOM_UI_ENABLED=$CUSTOM_UI_ENABLED)."
    return
  fi

  log "Applying custom EmulationStation interface settings..."

  if ! command -v python3 >/dev/null 2>&1; then
    log "python3 not found; skipping custom interface config."
    return
  fi

  local es_dir="$PI_HOME/.emulationstation"
  local es_settings="$es_dir/es_settings.cfg"

  runuser -u "$PI_USER" -- mkdir -p "$es_dir"

  runuser -u "$PI_USER" -- python3 - "$es_settings" "$CUSTOM_ES_THEME" "$CUSTOM_ES_TRANSITION_STYLE" "$CUSTOM_ES_SCREENSAVER_STYLE" "$CUSTOM_ES_UI_MODE" << 'PY'
import sys
import xml.etree.ElementTree as ET

settings_path, theme, transition, screensaver, ui_mode = sys.argv[1:]

try:
    tree = ET.parse(settings_path)
    root = tree.getroot()
except Exception:
    root = ET.Element("config")
    tree = ET.ElementTree(root)

def set_string(name: str, value: str) -> None:
    for elem in root.findall("string"):
        if elem.get("name") == name:
            elem.set("value", value)
            return
    ET.SubElement(root, "string", name=name, value=value)

set_string("ThemeSet", theme)
set_string("TransitionStyle", transition)
set_string("ScreenSaverBehavior", screensaver)
set_string("UIMode", ui_mode)

tree.write(settings_path, encoding="utf-8", xml_declaration=True)
PY


  log "Custom interface configured (theme=$CUSTOM_ES_THEME, ui_mode=$CUSTOM_ES_UI_MODE)."
}

main() {
  log "Starting DietPi RetroPie setup..."
  check_drive
  ensure_pi_user
  ensure_packages
  clone_repo
  install_retropie_setup
  create_dirs
  setup_samba
  setup_autologin
  setup_autostart_es
  setup_custom_interface

  log ""
  log "====================================="
  log "Setup complete! Next steps:"
  log "1. Run RetroPie-Setup:"
  log "   cd $RETROPIE_SETUP_DIR && ./retropie_setup.sh"
  log "2. Choose Basic Install"
  log "3. Install optional packages you want"
  log "4. Reboot"
  log "5. Pi will auto-login as $PI_USER and launch EmulationStation"
  log "6. Copy ROMs from Mac via Finder: smb://$(hostname -I | awk '{print $1}' | grep . || hostname) as $PI_USER"
  log "====================================="
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
