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
# Cross-builds the RetroArch video and audio filters from this tree and installs the ones in filters.txt.
# Usage: build_filters.sh <libretro dir>
set -eu

dest="$1"
cross="${CROSS_PREFIX:-arm-linux-gnueabihf-}"
list="$(dirname "$0")/filters.txt"
video_src=gfx/video_filters
audio_src=libretro-common/audio/dsp_filters

for src in "$video_src" "$audio_src"; do
  make -C "$src" -j"$(nproc)" platform=unix compiler="${cross}gcc"
  "${cross}strip" "$src"/*.so
done

mkdir -p "$dest/filters/video" "$dest/filters/audio"
while read -r file; do
  case "$file" in
    video/*) src="$video_src" ;;
    audio/*) src="$audio_src" ;;
  esac
  install -m 644 "$src/${file#*/}" "$dest/filters/$file"
done < "$list"
