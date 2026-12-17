#!/usr/bin/env bash

###############################################################################
# Overlay
###############################################################################
# Copy the Homebrew integration and the YutoriAo files into the image.
# Adapted from https://github.com/projectbluefin/finpilot (build/10-overlay.sh)
#
# rsync -K keeps existing symlinked directories in the image (for example
# /usr/local), where cp -a would fail.
###############################################################################

set -euo pipefail
shopt -s nullglob

echo "::group:: Overlay Homebrew integration"
# brew-setup.service installs Homebrew to /home/linuxbrew on the first boot.
# 18-base.sh adds the Homebrew path to the sudo secure_path.
rsync -rlK /ctx/oci/brew/ /
echo "::endgroup::"

echo "::group:: Overlay YutoriAo system files"
rsync -rlK /ctx/custom/usr/ /usr/
echo "::endgroup::"

echo "::group:: Copy Brewfiles, ujust recipes and Flatpak preinstall files"
# default.Brewfile goes to preinstall.d. brew-preinstall.service (from common,
# see 15-common.sh) installs it for each user after the login.
# The other Brewfiles are opt-in, for example "ujust install-fonts".
mkdir -p /usr/share/ublue-os/homebrew/preinstall.d/
cp /ctx/custom/brew/default.Brewfile /usr/share/ublue-os/homebrew/preinstall.d/
for brewfile in /ctx/custom/brew/*.Brewfile; do
  [[ "${brewfile##*/}" == default.Brewfile ]] && continue
  cp "${brewfile}" /usr/share/ublue-os/homebrew/
done

# Merge the recipes in a fixed order. The file is written new on each build.
mkdir -p /usr/share/ublue-os/just/
: >/usr/share/ublue-os/just/60-custom.just
mapfile -t recipes < <(find /ctx/custom/ujust -type f -iname '*.just' | LC_ALL=C sort)
for recipe in "${recipes[@]}"; do
  cat "${recipe}" >>/usr/share/ublue-os/just/60-custom.just
  printf '\n' >>/usr/share/ublue-os/just/60-custom.just
done

mkdir -p /usr/share/flatpak/preinstall.d/
cp /ctx/custom/flatpaks/*.preinstall /usr/share/flatpak/preinstall.d/
echo "::endgroup::"

echo "::group:: Copy user config files for new users"
# The niri and Ghostty user configs only include the system configs. Noctalia
# themes need a user config, because they add their includes there.
rsync -rl /usr/share/yutoriao/etc/skel/ /etc/skel/
echo "::endgroup::"

echo "::group:: Enable services"
systemctl enable brew-setup.service
systemctl enable brew-update.timer
systemctl enable brew-upgrade.timer
systemctl enable podman.socket
echo "::endgroup::"

shopt -u nullglob
