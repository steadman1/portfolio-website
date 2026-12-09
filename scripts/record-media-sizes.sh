#!/bin/sh
# Record the width and height of every image and video in public/media, in
# src/media-sizes.json ({ "/media/...": [width, height] }).
#
# The site uses them to size things before the file has loaded (e.g. the
# hover cards beside the work rows), so nothing jumps when it arrives.
# Run it after adding or replacing anything in public/media (optimize-media.sh
# runs it at the end). macOS only: uses the built-in `sips` and `mdls`.

set -e
cd "$(dirname "$0")/.."

out="src/media-sizes.json"
tmp="$out.tmp"

{
  echo "{"
  first=1
  find public/media -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.svg' -o -iname '*.mp4' \) | LC_ALL=C sort | while read -r f; do
    case "$f" in
      *.svg|*.SVG)
        # the root element's width and height (or else its viewBox)
        tag=$(tr '\n' ' ' < "$f" | sed -E 's/.*(<svg[^>]*>).*/\1/')
        w=$(echo "$tag" | sed -nE 's/.* width="([0-9.]+)(px)?".*/\1/p')
        h=$(echo "$tag" | sed -nE 's/.* height="([0-9.]+)(px)?".*/\1/p')
        if [ -z "$w" ] || [ -z "$h" ]; then
          set -- $(echo "$tag" | sed -nE 's/.*viewBox="([^"]+)".*/\1/p' | tr ',' ' ')
          w=$3; h=$4
        fi ;;
      *.mp4|*.MP4)
        w=$(mdls -raw -name kMDItemPixelWidth "$f" 2>/dev/null)
        h=$(mdls -raw -name kMDItemPixelHeight "$f" 2>/dev/null) ;;
      *)
        w=$(sips -g pixelWidth "$f" | awk '/pixelWidth/ {print $2}')
        h=$(sips -g pixelHeight "$f" | awk '/pixelHeight/ {print $2}') ;;
    esac
    case "$w$h" in ''|*null*|*[!0-9.]*) echo "skipped $f (size unknown)" >&2; continue ;; esac
    [ "$first" = 1 ] || echo ","
    first=0
    printf '  "%s": [%s, %s]' "${f#public}" "${w%.*}" "${h%.*}"
  done
  echo
  echo "}"
} > "$tmp"
mv "$tmp" "$out"
echo "sizes  $out"
