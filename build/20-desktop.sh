#!/usr/bin/env bash

###############################################################################
# Desktop
###############################################################################
# niri, the Noctalia shell, the Noctalia greeter, Ghostty and their services.
# Weak dependencies are off for the whole build (see Containerfile).
###############################################################################

# -x prints each command, which helps to find package problems in the build log.
set -euxo pipefail

# shellcheck source=/dev/null
source /ctx/build/copr-helpers.sh

echo "::group:: Install desktop packages"

# Noctalia is in the official Fedora repositories from Fedora 44.
# https://docs.noctalia.dev/noctalia/getting-started/installation/
dnf5 install -y \
  greetd \
  greetd-selinux \
  niri \
  noctalia \
  sound-theme-freedesktop \
  jetbrains-mono-fonts-all \
  adw-gtk3-theme \
  gnome-keyring \
  xdg-desktop-portal-gnome \
  xwayland-satellite \
  xdg-terminal-exec \
  btop

copr_install_isolated "scottames/ghostty" ghostty

echo "::endgroup::"

echo "::group:: Install the Noctalia greeter"

# https://github.com/noctalia-dev/noctalia-greeter
# The greeter is not in the Fedora repositories. It comes from the Terra repository.
# The terra-release package is installed without a GPG check, as the upstream docs show.
# All other Terra packages are installed with the GPG key from terra-release.
# 90-cleanup.sh disables the Terra repositories at the end of the build.
# TODO: Replace the unverified terra-release install with a pinned key, if Terra publishes one.
fedora_version="$(rpm -E %fedora)"
dnf5 install -y --nogpgcheck \
  --repofrompath "terra,https://repos.fyralabs.com/terra${fedora_version}" \
  terra-release
dnf5 install -y noctalia-greeter
dnf5 config-manager setopt 'terra*.enabled=0'

echo "::endgroup::"

echo "::group:: Enable desktop services"

systemctl enable greetd
systemctl enable yutoriao-flatpak-gtk-theme.service
systemctl --global enable app-com.mitchellh.ghostty.service

echo "::endgroup::"
