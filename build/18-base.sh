#!/usr/bin/env bash

###############################################################################
# Base
###############################################################################
# The parts of Universal Blue base-main that base-atomic and the common files
# do not have: the packages for yutoriao, automatic updates with uupd, printing,
# YubiKey and FIDO keys, the fingerprint reader, Thunderbolt docks, and Flathub.
# Also the authselect profile for the fingerprint and FIDO2 keys.
# Weak dependencies are off for the whole build (see Containerfile).
###############################################################################

# -x prints each command, which helps to find package problems in the build log.
set -euxo pipefail

# shellcheck source=/dev/null
source /ctx/build/copr-helpers.sh

# SHA-256 of the files of the Fedora authselect profile "local" (authselect
# 1.8.0), on which custom/usr/share/authselect/vendor/yutoriao/ is based.
AUTHSELECT_SYSTEM_AUTH_SHA256="94554168d3867f425c0332433070bf36d371b353173fd75c0981428219046fe2"
AUTHSELECT_PASSWORD_AUTH_SHA256="82127f94aa8e40241376d877470ee81d037ffd866e99178dede5f25c5fa22451"

# SHA-256 of https://dl.flathub.org/repo/flathub.flatpakrepo, as in finpilot.
FLATHUB_REPO_SHA256="3371dd250e61d9e1633630073fefda153cd4426f72f4afa0c3373ae2e8fea03a"

echo "::group:: Install base packages"

# just, gum, fzf and jq: the yutoriao command, its recipes and completions
# system-config-printer: a GUI to add printers. CUPS and the drivers are in base-atomic.
# yubikey-manager (ykman), pam-u2f and pamu2fcfg: manage YubiKeys, and use
#   FIDO keys for sudo and system prompts. libfido2 and pcsc-lite are in base-atomic.
# fido2-tools (fido2-token): show and change the settings of FIDO2 keys from
#   all vendors, for example alwaysUv. ykman works only with YubiKeys.
# fprintd and fprintd-pam: the fingerprint reader for the lock screen, sudo and
#   system prompts
# bolt: authorize Thunderbolt and USB4 docks
# fastfetch: system information in the terminal. The config is
#   /etc/xdg/fastfetch/config.jsonc (30-workarounds.sh).
# ddcutil: Noctalia uses it to set the brightness of external monitors over
#   DDC/CI (enable_ddcutil in 10-yutoriao.toml). The package brings the udev
#   rule for /dev/i2c-* and loads i2c-dev at boot, the same as in Bluefin.
# libva-intel-media-driver: video decoding on Intel GPUs (VA-API) in host
#   programs. The AMD drivers are in mesa-dri-drivers, which replaces
#   mesa-va-drivers. Flatpak apps get their drivers from the Flatpak runtime.
dnf5 install -y \
  just \
  gum \
  fzf \
  jq \
  system-config-printer \
  yubikey-manager \
  fido2-tools \
  pam-u2f \
  pamu2fcfg \
  fprintd \
  fprintd-pam \
  bolt \
  fastfetch \
  ddcutil \
  libva-intel-media-driver

echo "::endgroup::"

echo "::group:: Complete the yutoriao authselect profile"
# The profile "yutoriao" is the Fedora profile "local" with the fingerprint and
# FIDO2 lines only for sudo, su and the system prompts (polkit-1):
#   - The Noctalia lock screen reads the fingerprint itself over D-Bus. If its
#     PAM service (login) also waited for the finger, both would claim the sensor.
#   - The greeter stays password-only. The password also unlocks the keyring.
# 10-overlay.sh copied the changed files (system-auth, password-auth, README)
# from custom/usr/share/authselect/vendor/yutoriao/. Copy the other files
# unchanged from "local". The yutoriao recipes (custom-security.just) select it.
local_dir="/usr/share/authselect/default/local"
profile_dir="/usr/share/authselect/vendor/yutoriao"

# Our files are based on these versions of the Fedora files. If Fedora changes
# them, compare the new files with ours, update ours, then update the checksums.
if ! printf '%s  %s\n' \
  "${AUTHSELECT_SYSTEM_AUTH_SHA256}" "${local_dir}/system-auth" \
  "${AUTHSELECT_PASSWORD_AUTH_SHA256}" "${local_dir}/password-auth" |
  sha256sum --check --strict; then
  echo "::error::Fedora changed ${local_dir}. Update custom/usr/share/authselect/vendor/yutoriao/ and the checksums in 18-base.sh." >&2
  exit 1
fi

for file in "${local_dir}"/*; do
  [[ -e "${profile_dir}/${file##*/}" ]] || cp -a "${file}" "${profile_dir}/"
done
ls -l "${profile_dir}"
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
# uupd updates the image, Flatpaks, Homebrew and the distroboxes. The units come
# from the uupd RPM. Common turns off the distrobox updates, so
# YutoriAo turns them on again with its own file: /etc/uupd/config.json links
# to /usr/share/yutoriao/etc/uupd/config.json (30-workarounds.sh).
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
