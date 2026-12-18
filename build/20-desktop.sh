#!/usr/bin/env bash

###############################################################################
# Desktop
###############################################################################
# niri, the Noctalia shell, the Noctalia greeter, Ghostty, Nautilus, the power
# profiles and their services.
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

# Nautilus is the file manager. xdg-desktop-portal-gnome also uses it for the
# file chooser ("Open file" and "Save as" in Flatpak apps). Without Nautilus,
# these dialogs do not work. https://niri-wm.github.io/niri/Important-Software.html
# The weak dependencies of Nautilus are off, so install them here:
#   glycin-thumbnailer: thumbnails for images
#   gst-thumbnailers:   thumbnails for videos
#   gvfs-fuse:          network shares as normal paths for terminal programs
# gvfs-mtp (phones) and gvfs-smb (Windows and Samba shares) add more locations.
dnf5 install -y \
  nautilus \
  glycin-thumbnailer \
  gst-thumbnailers \
  gvfs-fuse \
  gvfs-mtp \
  gvfs-smb

copr_install_isolated "scottames/ghostty" ghostty

# Power profiles (power saver, balanced, performance). tuned-ppd gives the
# D-Bus interface of power-profiles-daemon, so the power profile control of
# Noctalia and powerprofilesctl work. Fedora Workstation uses the same package.
# custom/usr/lib/tmpfiles.d/yutoriao-tuned.conf creates the log folder with the
# correct SELinux label. Without it, tuned-ppd does not start.
dnf5 install -y \
  tuned \
  tuned-ppd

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
systemctl enable tuned.service
systemctl enable tuned-ppd.service
systemctl --global enable app-com.mitchellh.ghostty.service

echo "::endgroup::"
