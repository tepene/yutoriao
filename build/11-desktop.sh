#!/usr/bin/env bash

set -eoux pipefail

# shellcheck source=/dev/null
source /ctx/build/copr-helpers.sh
# shellcheck source=/dev/null
source /ctx/build/font-helpers.sh

echo "::group:: Install Desktop Packages"

# Install niri, greetd, the Noctalia shell and dependencies
# Noctalia is in the official Fedora repositories from Fedora 44.
# https://docs.noctalia.dev/noctalia/getting-started/installation/
dnf5 install --setopt=install_weak_deps=False -y \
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

# Noctalia greeter | https://github.com/noctalia-dev/noctalia-greeter
# The greeter is not in the Fedora repositories. It comes from the Terra repository.
# The terra-release package is installed without a GPG check, as the upstream docs show.
# All other Terra packages are installed with the GPG key from terra-release.
# TODO: Replace the unverified terra-release install with a pinned key, if Terra publishes one.
fedora_version="$(rpm -E %fedora)"
dnf5 install -y --nogpgcheck \
  --repofrompath "terra,https://repos.fyralabs.com/terra${fedora_version}" \
  terra-release
dnf5 install -y noctalia-greeter
# Keep Terra disabled, so that only the greeter comes from it
dnf5 config-manager setopt 'terra*.enabled=0'

# Fonts
install_fonts "https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/NerdFontsSymbolsOnly.zip"

# Enable services
systemctl enable greetd
systemctl enable yutoriao-flatpak-gtk-theme.service
systemctl --global enable app-com.mitchellh.ghostty.service

echo "::endgroup::"
