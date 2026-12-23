#!/bin/bash
#
# Make the YutoriAo graphics again. Run it after a change to the text, the
# colors or the sizes below, then commit the new files. The build only copies
# them, so it needs no ImageMagick and no Japanese font.
#   watermark.png  ゆとり青 for the boot graphic (Plymouth theme yutoriao)
#   logo.svg          青 for the control-center button of the bar
#   greeter-logo.svg  青 for the greeter, with more empty space around it
#   fastfetch-logo.png 青 for fastfetch in Ghostty (the PNG of logo.svg)
#
# Needs: ImageMagick (magick) and the font Noto Sans CJK JP Light.
# Also writes previews on the background color to output/assets-preview/.
#
#MISE description="Make the boot graphic and the logo again"

set -euo pipefail

readonly WATERMARK="custom/usr/share/plymouth/themes/yutoriao/watermark.png"
readonly LOGO="custom/usr/share/yutoriao/logo.svg"
readonly GREETER_LOGO="custom/usr/share/yutoriao/greeter-logo.svg"
readonly FASTFETCH_LOGO="custom/usr/share/yutoriao/fastfetch-logo.png"
readonly PREVIEW_DIR="output/assets-preview"
readonly FONT="Noto-Sans-CJK-JP-Light"
readonly TEXT_GRAY="ゆとり"
readonly TEXT_BLUE="青"
readonly COLOR_GRAY="#e6edf3"
readonly COLOR_BLUE="#4a90d9"
# The same color as BackgroundStartColor in yutoriao.plymouth.
readonly COLOR_BACKGROUND="#0d1117"
readonly WATERMARK_POINT_SIZE=72
# The logo is a square PNG inside an SVG. The greeter shows it at 64 px
# (128 px at scale 2), so 512 px stays sharp.
readonly LOGO_SIZE=512
# The part of the square that 青 fills, in percent. The bar icon fills its
# place. The greeter always uses a box of 64 px, so only empty space around
# 青 makes it smaller there.
readonly LOGO_FILL=92
readonly GREETER_LOGO_FILL=60

# -strip and the excluded chunks remove the time stamps, so the same input
# gives the same file.
readonly -a PNG_OPTIONS=(-strip -define "png:exclude-chunks=date,time")

#######################################
# Stop if the font is not installed.
# Arguments:
#   None
#######################################
check_font() {
  # Read the full list first. With pipefail, "grep -q" in a pipe can stop
  # magick early (SIGPIPE), and the pipe then fails.
  local fonts
  fonts="$(magick -list font)"
  if ! grep -qx "  Font: ${FONT}" <<<"${fonts}"; then
    echo "The font ${FONT} is not installed." >&2
    return 1
  fi
}

#######################################
# Write watermark.png: ゆとり in gray, 青 in blue.
# Arguments:
#   None
#######################################
make_watermark() {
  magick \
    -background none -font "${FONT}" -pointsize "${WATERMARK_POINT_SIZE}" \
    -fill "${COLOR_GRAY}" label:"${TEXT_GRAY}" \
    -fill "${COLOR_BLUE}" label:"${TEXT_BLUE}" \
    +append +repage "${PNG_OPTIONS[@]}" \
    "${WATERMARK}"
}

#######################################
# Write a logo: 青 in blue, centered in a square, as a PNG inside an SVG.
# The greeter loads only SVG files.
# Arguments:
#   The output file.
#   The part of the square that 青 fills, in percent.
#######################################
make_logo() {
  local -r output="$1"
  local -r fill="$2"
  local png
  png="$(
    magick \
      -background none -font "${FONT}" -pointsize $((LOGO_SIZE * 3 / 4)) \
      -fill "${COLOR_BLUE}" label:"${TEXT_BLUE}" -trim +repage \
      -resize "$((LOGO_SIZE * fill / 100))x$((LOGO_SIZE * fill / 100))" \
      -gravity center -extent "${LOGO_SIZE}x${LOGO_SIZE}" \
      "${PNG_OPTIONS[@]}" png:- | base64 -w 0
  )"
  cat >"${output}" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!-- 青 (ao, blue) of ゆとり青. Made by "mise run assets". Do not edit. -->
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="${LOGO_SIZE}" height="${LOGO_SIZE}" viewBox="0 0 ${LOGO_SIZE} ${LOGO_SIZE}">
  <image width="${LOGO_SIZE}" height="${LOGO_SIZE}" xlink:href="data:image/png;base64,${png}"/>
</svg>
EOF
}

#######################################
# Write the PNG of logo.svg for fastfetch. The kitty-direct logo of fastfetch
# sends the file path to Ghostty, and Ghostty reads only PNG files.
# Arguments:
#   None
#######################################
make_fastfetch_logo() {
  sed -n 's/.*base64,\([^"]*\)".*/\1/p' "${LOGO}" | base64 -d >"${FASTFETCH_LOGO}"
}

#######################################
# Write the previews: the boot graphic at 1280x800, and the greeter logo at
# 64 px and 128 px, as the greeter shows it.
# Arguments:
#   None
#######################################
make_previews() {
  mkdir -p "${PREVIEW_DIR}"
  magick -size 1280x800 "xc:${COLOR_BACKGROUND}" "${WATERMARK}" \
    -gravity center -composite "${PREVIEW_DIR}/boot.png"
  magick -size 320x200 "xc:${COLOR_BACKGROUND}" \
    \( -background none "${GREETER_LOGO}" -resize 64x64 \) -gravity west -geometry +40+0 -composite \
    \( -background none "${GREETER_LOGO}" -resize 128x128 \) -gravity east -geometry +40+0 -composite \
    "${PREVIEW_DIR}/logo.png"
}

#######################################
# Make all graphics and the previews.
# Arguments:
#   None
#######################################
main() {
  check_font
  mkdir -p "$(dirname "${LOGO}")"
  make_watermark
  make_logo "${LOGO}" "${LOGO_FILL}"
  make_logo "${GREETER_LOGO}" "${GREETER_LOGO_FILL}"
  make_fastfetch_logo
  make_previews
  magick identify "${WATERMARK}" "${LOGO}" "${GREETER_LOGO}" "${FASTFETCH_LOGO}"
  echo "Previews: ${PREVIEW_DIR}/"
}

main "$@"
