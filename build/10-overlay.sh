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

echo "::group:: Copy Brewfiles, yutoriao recipes and Flatpak preinstall files"
# default.Brewfile goes to preinstall.d. brew-preinstall.service (from common,
# see 05-common.sh) installs it for each user after the login.
# The other Brewfiles are opt-in, for example "yutoriao install-fonts". Only
# the yutoriao recipes read them, so they go to /usr/share/yutoriao/brew/.
mkdir -p /usr/share/ublue-os/homebrew/preinstall.d/ /usr/share/yutoriao/brew/
cp /ctx/custom/brew/default.Brewfile /usr/share/ublue-os/homebrew/preinstall.d/
for brewfile in /ctx/custom/brew/*.Brewfile; do
  [[ "${brewfile##*/}" == default.Brewfile ]] && continue
  cp "${brewfile}" /usr/share/yutoriao/brew/
done

# Put all recipe files into the one file that /usr/bin/yutoriao reads. The
# name order puts 00-main.just (the default recipe) first. "mise run lint"
# merges the files in the same way and parses the result.
just_file="/usr/share/yutoriao/just/yutoriao.just"
mkdir -p "$(dirname "${just_file}")"
: >"${just_file}"
mapfile -t recipes < <(find /ctx/custom/just -type f -iname '*.just' | LC_ALL=C sort)
for recipe in "${recipes[@]}"; do
  cat "${recipe}" >>"${just_file}"
  printf '\n' >>"${just_file}"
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
