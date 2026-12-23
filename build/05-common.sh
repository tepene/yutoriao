#!/usr/bin/env bash

###############################################################################
# Common
###############################################################################
# Copy the shared files of Project Bluefin and Aurora into the image:
# https://github.com/projectbluefin/common (system_files/shared)
# Adapted from https://github.com/projectbluefin/finpilot (build/10-overlay.sh)
#
# These files replace parts of Universal Blue base-main: the uupd units and
# config, the container signature policy, udev rules (for example FIDO and
# YubiKey keys) and the first-boot setup services. YutoriAo does not use ujust
# and the recipes of common. It has its own command, yutoriao.
#
# Some files are for Bluefin only, or add services that YutoriAo does not want.
# This script removes them. rm runs without -f, so the build stops if one of
# these files moves upstream. Then update the list.
#
# This script runs before 10-overlay.sh. Thus the YutoriAo files replace the
# common files that have the same path.
###############################################################################

set -euo pipefail

COMMON="/ctx/oci/common"

echo "::group:: Overlay the common files"
rsync -rlK "${COMMON}/" /
echo "::endgroup::"

echo "::group:: Remove the files that YutoriAo does not use"

# Flatpark: an extra Flatpak remote and its filter. YutoriAo uses only Flathub.
rm -v \
  /usr/share/flatpak/flatpark.filter \
  /usr/share/flatpak/remotes.d/flatpark.flatpakrepo \
  /usr/lib/systemd/system/flatpark-filter-copy.path \
  /usr/lib/systemd/system/flatpark-filter-copy.service
sed -i '/flatpark-filter-copy/d' \
  /usr/lib/systemd/system-preset/02-flatpak-appstream-refresh.preset

# countme: a daily count of Bluefin systems. It sends nothing for other images,
# but YutoriAo does not ship it.
rm -v \
  /usr/libexec/projectbluefin-countme \
  /usr/lib/systemd/system/projectbluefin-countme.service \
  /usr/lib/systemd/system/projectbluefin-countme.timer \
  /usr/lib/systemd/system/timers.target.wants/projectbluefin-countme.timer \
  /usr/lib/systemd/system-preset/03-projectbluefin-countme.preset

# ChairLift and Bluefin Report: GUI apps of Bluefin.
rm -v \
  /usr/bin/chairlift-helper \
  /usr/share/applications/io.projectbluefin.chairlift.desktop \
  /usr/share/applications/io.projectbluefin.Report.desktop \
  /usr/share/icons/hicolor/scalable/apps/io.projectbluefin.chairlift.svg \
  /usr/share/icons/hicolor/scalable/apps/io.projectbluefin.Report.svg \
  /usr/share/icons/hicolor/symbolic/apps/io.projectbluefin.chairlift-symbolic.svg \
  /usr/share/icons/hicolor/symbolic/apps/io.projectbluefin.Report-symbolic.svg \
  /usr/share/polkit-1/actions/io.projectbluefin.chairlift.bootc.policy \
  /usr/share/polkit-1/actions/io.projectbluefin.chairlift.ublue.policy \
  /usr/share/glib-2.0/schemas/io.projectbluefin.chairlift.livery.gschema.xml \
  /usr/share/glib-2.0/schemas/io.projectbluefin.chairlift.updates.gschema.xml \
  /usr/share/glib-2.0/schemas/io.projectbluefin.chairlift.firstrun.gschema.xml \
  /usr/share/glib-2.0/schemas/io.projectbluefin.chairlift.printers.gschema.xml \
  /usr/share/ublue-os/homebrew/preinstall.d/chairlift.Brewfile \
  /usr/share/ublue-os/homebrew/preinstall.d/bluefin-report.Brewfile
rm -rv /usr/share/chairlift

# The fastfetch wrapper of Bluefin. The aliases (fastfetch, neofetch) run
# ublue-fastfetch, which loads a Bluefin-only config that common does not ship
# in shared. YutoriAo runs fastfetch with its own config (30-workarounds.sh).
rm -v \
  /etc/profile.d/ublue-fastfetch.sh \
  /usr/bin/ublue-fastfetch \
  /usr/bin/ublue-bling-fastfetch

# The CLI tools of Bluefin. brew-preinstall.service installs this file for each
# user. YutoriAo installs its own default.Brewfile instead (10-overlay.sh).
rm -v /usr/share/ublue-os/homebrew/preinstall.d/system-cli.Brewfile

# The opt-in Brewfiles of Bluefin. YutoriAo has its own in custom/brew/, which
# go to /usr/share/yutoriao/brew/ (10-overlay.sh).
# The OEM Brewfiles in /usr/share/ublue-os/oem/ stay. They apply only to their
# hardware (ASUS, Framework).
rm -v \
  /usr/share/ublue-os/homebrew/ai-tools.Brewfile \
  /usr/share/ublue-os/homebrew/artwork.Brewfile \
  /usr/share/ublue-os/homebrew/cli.Brewfile \
  /usr/share/ublue-os/homebrew/cncf.Brewfile \
  /usr/share/ublue-os/homebrew/experimental-ide.Brewfile \
  /usr/share/ublue-os/homebrew/fonts.Brewfile \
  /usr/share/ublue-os/homebrew/fonts-dev.Brewfile \
  /usr/share/ublue-os/homebrew/ide.Brewfile \
  /usr/share/ublue-os/homebrew/k8s-tools.Brewfile \
  /usr/share/ublue-os/homebrew/nsl.Brewfile \
  /usr/share/ublue-os/homebrew/swift.Brewfile

# uwelcome: a banner in each new terminal. fish_greeting.fish starts it in fish.
# Without this file, fish shows its own greeting.
rm -v \
  /usr/bin/uwelcome \
  /etc/profile.d/uwelcome.sh \
  /usr/share/fish/vendor_conf.d/fish_greeting.fish
rm -rv /etc/uwelcome

# Documentation for AI agents and the Goose config of Bluefin.
rm -rv \
  /usr/share/ublue-os/agent \
  /usr/share/ublue-os/goose

# ujust and the recipes of common. YutoriAo has its own command, yutoriao, with
# its own recipes (custom/just/, see 10-overlay.sh). Some recipes were copied
# one time from common. Thus an update of common does not change the commands.
# luks-tpm2-autounlock stays: yutoriao toggle-tpm2 uses it.
rm -v \
  /usr/bin/ujust \
  /usr/share/bash-completion/completions/ujust \
  /usr/share/fish/vendor_completions.d/ujust.fish \
  /usr/share/zsh/site-functions/_ujust
rm -rv /usr/share/ublue-os/just

# YutoriAo has its own Ghostty config with a different file name
# (10-overlay.sh copies it to /etc/skel).
rm -v /etc/skel/.config/ghostty/config.ghostty

echo "::endgroup::"

echo "::group:: Compile the GSettings schemas"
glib-compile-schemas /usr/share/glib-2.0/schemas
echo "::endgroup::"

echo "::group:: Enable the common services"
systemctl enable flatpak-preinstall.service
systemctl enable flatpak-appstream-refresh.timer
systemctl enable ublue-system-setup.service
systemctl --global enable ublue-user-setup.service
systemctl --global enable brew-preinstall.service
echo "::endgroup::"
