#!/bin/sh
#  Copyright (C) 2026 DefKorns (https://defkorns.github.io/LICENSE)
#
#  This program is free software: you can redistribute it and/or modify
#  it under the terms of the GNU General Public License as published by
#  the Free Software Foundation, either version 3 of the License, or
#  (at your option) any later version.
#
#  This program is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#
#  You should have received a copy of the GNU General Public License
#  along with this program.  If not, see <https://www.gnu.org/licenses/>.

# Downloads the assets (Ozone, XMB monochrome theme and sounds, cut down by retroarch-snesce-cores)
# and the udev joypad profiles the hmod ships. ASSETS_URL overrides where the assets come from.
# Usage: fetch_assets.sh <libretro dir>
set -eu

dest="$1"
assets_url="${ASSETS_URL:-https://defkorns.github.io/retroarch-snesce-cores/frontend/assets.tar.gz}"
autoconfig_ref=2f73cbf1f74904233f1c91a5c8e220565a880375
database_ref=2c93952f3cdf02837d2b34112aea5ee844d42b8b

mkdir -p "$dest/joypad_autoconf"
curl -fsSL -o "$dest/assets.tar.gz" "$assets_url"
curl -fsSL -o "$dest/assets.tar.sha256" "${assets_url%.gz}.sha256"
gzip -dc "$dest/assets.tar.gz" > "$dest/assets.tar"
echo "$(cat "$dest/assets.tar.sha256")  $dest/assets.tar" | sha256sum -c -
rm -rf "$dest/assets.new"
mkdir -p "$dest/assets.new"
tar -xf "$dest/assets.tar" -C "$dest/assets.new"
rm -rf "$dest/assets"
mv "$dest/assets.new" "$dest/assets"
rm -f "$dest/assets.tar.gz" "$dest/assets.tar" "$dest/assets.tar.sha256"
# the legacy /bin names of the cores, read by retroarch-shortcuts; without it only the core names get a shortcut
curl -fsSL -o "$dest/shortcuts.list" "${assets_url%/*}/shortcuts.list" || echo "no shortcuts.list at ${assets_url%/*}" >&2
curl -fsSL "https://codeload.github.com/libretro/retroarch-joypad-autoconfig/tar.gz/$autoconfig_ref" \
  | tar -xz --strip-components=1 -C "$dest/joypad_autoconf" --wildcards '*/udev'
rm -rf "$dest/database/cursors"
mkdir -p "$dest/database/cursors"
for cursor in list_all_ps1_games_from_publisher_eidos list_all_ps1_games_with_an_edge_rating_of_9_out_of_10 \
  list_all_ps1_games_with_uk_origin list_all_snes_games_released_on_october_1995 list_all_snes_streetfighter_games; do
  curl -fsSL -o "$dest/database/cursors/$cursor.dbc" "https://raw.githubusercontent.com/libretro/libretro-database/$database_ref/cursors/$cursor.dbc"
done
# some upstream profiles use CRLF, which hmod-check rejects
find "$dest/joypad_autoconf" -name '*.cfg' -exec sed -i 's/\r$//' {} +
# upstream maps no stick axes for the Clovercon, so the Wii Classic Controller sticks never reach RetroArch
for pad in Nintendo_Clovercon_-_controller1 Nintendo_Clovercon_-_controller2; do
  # Home quits through retroarch_watchdog, and RetroArch ignores SIGTERM while its menu is open
  sed -i '/^input_menu_toggle_btn/d' "$dest/joypad_autoconf/udev/$pad.cfg"
  cat >> "$dest/joypad_autoconf/udev/$pad.cfg" <<'EOF'

input_l_x_plus_axis = "+0"
input_l_x_minus_axis = "-0"
input_l_y_plus_axis = "+1"
input_l_y_minus_axis = "-1"
input_r_x_plus_axis = "+3"
input_r_x_minus_axis = "-3"
input_r_y_plus_axis = "+4"
input_r_y_minus_axis = "-4"
EOF
done
# upstream puts the MD Mini 2 pad D-pad on the wrong axes and has no profile for the Retro-bit 6B USB pad
cp "$(dirname "$0")"/autoconfig_overrides/*.cfg "$dest/joypad_autoconf/udev/"
