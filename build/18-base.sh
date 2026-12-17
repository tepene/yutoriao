#!/usr/bin/env bash

###############################################################################
# Base
###############################################################################
# The parts of Universal Blue base-main that base-atomic and the common files
# do not have: the packages for ujust, automatic updates with uupd, printing,
# YubiKey and FIDO keys, Thunderbolt docks, and Flathub.
# Weak dependencies are off for the whole build (see Containerfile).
###############################################################################

# -x prints each command, which helps to find package problems in the build log.
set -euxo pipefail

# shellcheck source=/dev/null
source /ctx/build/copr-helpers.sh

# The ujust recipes of common need just 1.56 or later (see 00-entry.just).
JUST_MIN_VERSION="1.56.0"

# SHA-256 of https://dl.flathub.org/repo/flathub.flatpakrepo, as in finpilot.
FLATHUB_REPO_SHA256="3371dd250e61d9e1633630073fefda153cd4426f72f4afa0c3373ae2e8fea03a"

echo "::group:: Install base packages"

# just, gum, fzf and jq: ujust and its recipes
# system-config-printer: a GUI to add printers. CUPS and the drivers are in base-atomic.
# yubikey-manager (ykman), pam-u2f and pamu2fcfg: manage YubiKeys, and use
#   FIDO keys for sudo and the login. libfido2 and pcsc-lite are in base-atomic.
# bolt: authorize Thunderbolt and USB4 docks
dnf5 install -y \
  just \
  gum \
  fzf \
  jq \
  system-config-printer \
  yubikey-manager \
  pam-u2f \
  pamu2fcfg \
  bolt

just_version="$(just --version | awk '{ print $2 }')"
if [[ "$(printf '%s\n%s\n' "${JUST_MIN_VERSION}" "${just_version}" | sort -V | head -n1)" != "${JUST_MIN_VERSION}" ]]; then
  echo "::error::just ${just_version} is too old. ujust needs ${JUST_MIN_VERSION} or later." >&2
  exit 1
fi

echo "::endgroup::"

echo "::group:: Remove the Firefox RPM"
# Firefox comes from Flathub (custom/flatpaks/default.preinstall). The Flatpak
# gets updates through uupd soon after each release, and it brings its own
# codecs. The RPM changes only with a new image and cannot play H.264 with
# ffmpeg-free.
dnf5 remove -y firefox firefox-langpacks
echo "::endgroup::"

echo "::group:: Install uupd"
# https://github.com/ublue-os/uupd
# uupd updates the image, Flatpaks, Homebrew and Distrobox. The units and
# /etc/uupd/config.json come from common (15-common.sh).
copr_install_isolated "ublue-os/packages" uupd
echo "::endgroup::"

echo "::group:: Enable automatic updates"
systemctl enable uupd.timer
systemctl enable uupd-resume.timer
# uupd replaces the rpm-ostree automatic updates.
# https://github.com/ublue-os/uupd#installation
if [[ -e /usr/lib/systemd/system/rpm-ostreed-automatic.timer ]]; then
  systemctl disable rpm-ostreed-automatic.timer
fi
echo "::endgroup::"

echo "::group:: Add the Flathub remote"
# base-atomic adds the Fedora Flatpak remote on the first boot. YutoriAo uses
# only Flathub, so disable that service and add Flathub here.
if [[ -e /usr/lib/systemd/system/flatpak-add-fedora-repos.service ]]; then
  systemctl disable flatpak-add-fedora-repos.service
fi
install -d -m 0755 /etc/flatpak/remotes.d
flathub_tmp="$(mktemp)"
curl --fail --retry 3 --silent --show-error \
  --output "${flathub_tmp}" \
  https://dl.flathub.org/repo/flathub.flatpakrepo
echo "${FLATHUB_REPO_SHA256}  ${flathub_tmp}" | sha256sum --check --strict
install -m 0644 "${flathub_tmp}" /etc/flatpak/remotes.d/flathub.flatpakrepo
rm -f "${flathub_tmp}"
echo "::endgroup::"

echo "::group:: Add Homebrew to the sudo path"
# Lets "sudo <command>" find programs from Homebrew. The system paths come first.
sudoers_file="/etc/sudoers.d/yutoriao-brew"
cat >"${sudoers_file}" <<'EOF'
Defaults secure_path = /usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/home/linuxbrew/.linuxbrew/bin:/home/linuxbrew/.linuxbrew/sbin
EOF
chmod 0440 "${sudoers_file}"
visudo -c -f "${sudoers_file}"
echo "::endgroup::"
