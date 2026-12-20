#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source ./setup.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ROMS_DIR="$tmp/roms"
ROMS2_DIR="$tmp/roms2"
EXTRA_DIR="$tmp/extra"
RETROPIE_DIR="$tmp/RetroPie"
mountpoint() { [[ "$2" != "$missing" ]]; }
runuser() { shift 3; "$@"; }
for missing in "$ROMS_DIR" "$ROMS2_DIR" "$EXTRA_DIR"; do
  if (check_drive); then exit 1; fi
done
missing=''
check_drive
mkdir -p "$EXTRA_DIR" "$RETROPIE_DIR/roms"
touch "$RETROPIE_DIR/roms/keep"
create_dirs
create_dirs
[[ -f "$RETROPIE_DIR/roms.bak/keep" && ! -L "$ROMS_DIR/roms" ]]
for system in gamecube wii ps2 xbox; do
  [[ "$RETROPIE_DIR/roms/$system" -ef "$ROMS2_DIR/$system" ]]
done
printf '[global]\n[other]\npath = /keep\n' > "$tmp/orig"
render_samba "$tmp/orig" > "$tmp/first"
render_samba "$tmp/first" > "$tmp/second"
cmp "$tmp/first" "$tmp/second"
grep -qx 'path = /keep' "$tmp/first"
[[ $(grep -c '^guest ok = no$' "$tmp/first") == 3 ]]
[[ $(grep -c '^valid users = pi$' "$tmp/first") == 3 ]]
if grep -q 'guest ok = yes' "$tmp/first"; then exit 1; fi
printf '[ROMs]\npath = /custom\n' > "$tmp/custom"
if render_samba "$tmp/custom" > "$tmp/out"; then exit 1; fi
[[ ! -s "$tmp/out" ]]
PI_HOME="$tmp"
systemctl() { :; }
printf 'export KEEP=1\n' > "$tmp/.profile"
setup_autostart_es
setup_autostart_es
[[ ! -e "$tmp/.bash_profile" ]]
grep -qx 'export KEEP=1' "$tmp/.profile"
grep -qx 'export KEEP=1' "$tmp/.profile.pre-retropie"
[[ $(grep -c '^  emulationstation$' "$tmp/.profile") == 1 ]]
printf abc > "$ROMS_DIR/nes/a"
printf abc > "$ROMS2_DIR/wii/b"
for args in 1 2; do
  roots=("$RETROPIE_DIR/roms" "$ROMS2_DIR")
  bash rom_inventory.sh "${roots[@]:0:args}" > "$tmp/list"
  [[ $(grep -c ',3,ba7816bf' "$tmp/list") == 2 ]]
done
