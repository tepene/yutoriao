#!/usr/bin/env bash

###############################################################################
# Desktop
###############################################################################
# niri, the Noctalia shell, the Noctalia greeter, Ghostty, Nautilus, the power
# profiles, the VPN plugins, nwg-displays, starship, the wallpapers, the boot
# graphic and the services.
# Weak dependencies are off for the whole build (see Containerfile).
###############################################################################

# -x prints each command, which helps to find package problems in the build log.
set -euxo pipefail

# shellcheck source=/dev/null
source /ctx/build/copr-helpers.sh

# nwg-displays, the monitor settings app. The build uses the source of this
# commit. Renovate updates the version and the commit together.
NWG_DISPLAYS_VERSION="v0.5.0"
NWG_DISPLAYS_COMMIT="412eff2779cf123f308753faab1a182dd474ba7a"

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
  gnome-keyring-pam \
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

echo "::group:: Install VPN plugins"

# NetworkManager plugins for company VPNs. WireGuard needs no plugin.
# Each plugin comes with its -gnome package:
#   - The auth dialog helper. Noctalia (5.5.0 or later) runs it to ask for the
#     VPN secrets, for example the password or the SSO login of OpenConnect
#     (src/dbus/network/vpn_auth_dialog.h in the Noctalia source).
#   - The plugin page in nm-connection-editor, the GUI to create or import a
#     VPN connection.
# No nm-applet: Noctalia is the secret agent. A second agent can show a second
# password prompt.
# The plugins:
#   openvpn      OpenVPN
#   openconnect  Cisco AnyConnect, GlobalProtect, Fortinet, Pulse/Ivanti, F5.
#                Its -gnome package brings WebKitGTK for the SSO login.
#   vpnc         Cisco IPsec (before AnyConnect)
#   libreswan    IPsec IKEv1 and IKEv2
#   l2tp         L2TP over IPsec
#   fortisslvpn  FortiGate SSL VPN
#   sstp         Microsoft SSTP
# Not installed: pptp (broken encryption), strongswan (the same job as
# libreswan, and the two IPsec daemons can conflict), iodine and ssh.
dnf5 install -y \
  nm-connection-editor \
  NetworkManager-openvpn \
  NetworkManager-openvpn-gnome \
  NetworkManager-openconnect \
  NetworkManager-openconnect-gnome \
  NetworkManager-vpnc \
  NetworkManager-vpnc-gnome \
  NetworkManager-libreswan \
  NetworkManager-libreswan-gnome \
  NetworkManager-l2tp \
  NetworkManager-l2tp-gnome \
  NetworkManager-fortisslvpn \
  NetworkManager-fortisslvpn-gnome \
  NetworkManager-sstp \
  NetworkManager-sstp-gnome

echo "::endgroup::"

echo "::group:: Install nwg-displays"

# https://github.com/nwg-piotr/nwg-displays
# A GUI to arrange the monitors, and to set the resolution and the scale.
# It writes ~/.config/niri/monitor.kdl and adds an include for this file to
# ~/.config/niri/config.kdl. nwg-displays is not in Fedora, COPR or Flathub,
# so build it from the source, the same as its install.sh.
# Runtime: GTK 3, gtk-layer-shell and PyGObject. python3-i3ipc is for sway only.
dnf5 install -y \
  gtk3 \
  gtk-layer-shell \
  python3-gobject

# Remove the build tools after the build. Remove only the tools that the
# image did not have before, so that no other package loses a dependency.
build_deps=(python3-build python3-installer python3-wheel python3-setuptools)
new_build_deps=()
for package in "${build_deps[@]}"; do
  if ! rpm -q --quiet "${package}"; then
    new_build_deps+=("${package}")
  fi
done
dnf5 install -y "${build_deps[@]}"

src_dir="$(mktemp -d)"
curl --fail --retry 3 --silent --show-error --location \
  "https://github.com/nwg-piotr/nwg-displays/archive/${NWG_DISPLAYS_COMMIT}.tar.gz" |
  tar -xz -C "${src_dir}" --strip-components=1
# Stop the build if the commit does not belong to the version.
grep -q "version=\"${NWG_DISPLAYS_VERSION#v}\"" "${src_dir}/setup.py"
(cd "${src_dir}" && python3 -m build --wheel --no-isolation)
# --prefix /usr: without it, the files go to /usr/local, which is in /var on
# bootc systems. Image updates do not change /var.
python3 -m installer --prefix /usr "${src_dir}"/dist/*.whl
install -D -m 0644 -t /usr/share/applications "${src_dir}/nwg-displays.desktop"
install -D -m 0644 -t /usr/share/pixmaps "${src_dir}/nwg-displays.svg"
install -D -m 0644 -t /usr/share/licenses/nwg-displays "${src_dir}/LICENSE"
rm -rf "${src_dir}"

if ((${#new_build_deps[@]} > 0)); then
  dnf5 remove -y "${new_build_deps[@]}"
fi
test -x /usr/bin/nwg-displays
# Stop the build if a runtime module is missing, for example after the
# removal of the build tools.
python3 -c "import nwg_displays.tools"

echo "::endgroup::"

echo "::group:: Install the Noctalia greeter and starship"

# https://github.com/noctalia-dev/noctalia-greeter
# https://starship.rs (the shell prompt, started by /etc/profile.d/yutoriao-shell.sh)
# The greeter and starship are not in the Fedora repositories. They come from
# the Terra repository. starship recommends a Nerd Font, which the build does
# not install (weak dependencies are off).
#
# The Terra key is pinned in build/keys/. dnf checks terra-release and
# terra-gpg-keys with this key, so no Terra package is installed without a
# signature check. The upstream docs use --nogpgcheck for terra-release.
# terra-gpg-keys then installs the same key for the repository file, and the
# build checks that the two keys are the same.
# Terra 45 key, fingerprint C2AC 0212 4AF1 14F0 8659 2E3C 8DDE 7D14 C1C2 3D8C.
# Checked in December 2026: the same file is in the terra-gpg-keys package and
# in https://github.com/terrapkg/packages (anda/terra/gpg-keys/).
# Terra has one key for each Fedora release. If the key changes or Fedora
# gets a new version, the build stops here. Then check the new key from the
# two sources and replace the file and the checksum.
# 90-cleanup.sh disables the Terra repositories at the end of the build.
fedora_version="$(rpm -E %fedora)"
terra_key="/ctx/build/keys/RPM-GPG-KEY-terra${fedora_version}"
echo "411e0c66b22a3f3d79651c05b13c0dbcd9edd72f6839e5e33d1fd5e1c6248f7b  ${terra_key}" | sha256sum --check
dnf5 install -y \
  --repofrompath "terra,https://repos.fyralabs.com/terra${fedora_version}" \
  --setopt=terra.gpgcheck=1 \
  --setopt="terra.gpgkey=file://${terra_key}" \
  terra-release
# terra-gpg-keys 45-4 (2026-12-31) moved the keys from /etc/pki/rpm-gpg to
# /usr/share/pki/rpm-gpg. terra.repo reads the key from the new folder.
cmp "${terra_key}" "/usr/share/pki/rpm-gpg/RPM-GPG-KEY-terra${fedora_version}"
dnf5 install -y noctalia-greeter starship
dnf5 config-manager setopt 'terra*.enabled=0'
test -x /usr/bin/starship

# The prompt in the Nix box (/usr/libexec/yutoriao-nix): the default prompt
# with the Nix logo (Nerd Font U+F313) instead of "⬢ [nix]". The container
# module shows only in a container, and only the Nix box uses this file.
# Ghostty has a built-in Nerd Font for the logo. starship.toml must not have
# a [container] section, because TOML does not permit a table two times.
if grep -q '^\[container\]' /usr/share/yutoriao/starship.toml; then
  echo "starship.toml has a [container] section. Change the Nix box prompt." >&2
  exit 1
fi
# "\uf313" is a TOML escape, so the build locale has no effect.
{
  cat /usr/share/yutoriao/starship.toml
  cat <<'EOF'

# Nix box: added by build/20-desktop.sh
[container]
format = "[\uf313 ]($style)"
style = "bold blue"
EOF
} >/usr/share/yutoriao/starship-nix.toml
# starship ignores a file with a TOML error and uses its defaults, without an
# error. Thus make sure that starship reads the new style.
nix_prompt="$(STARSHIP_CONFIG=/usr/share/yutoriao/starship-nix.toml starship print-config container)"
grep -q '^style = "bold blue"$' <<<"${nix_prompt}"

echo "::endgroup::"

echo "::group:: Wallpapers"

# Wallpaper pairs for light and dark mode. The wallpaper picker of Noctalia shows
# the folder of the active mode (directory_light and directory_dark in
# 10-yutoriao.toml). When the mode changes, /usr/libexec/yutoriao-wallpaper-mode
# sets the pair of the current wallpaper. A pair has the same file name in the
# light and the dark folder. The folders contain links to the package files.
# Noctalia and the greeter read JPEG XL. The packages pull in
# jxl-pixbuf-loader for the thumbnails in Nautilus.
dnf5 install -y \
  fedora-workstation-backgrounds \
  f43-backgrounds-base \
  f44-backgrounds-base \
  f45-backgrounds-base \
  desktop-backgrounds-waves \
  gnome-backgrounds

backgrounds=/usr/share/backgrounds
wallpaper_dir="${backgrounds}/yutoriao"
install -d -m 0755 "${wallpaper_dir}/light" "${wallpaper_dir}/dark"

# add_pair <name> <light file> <dark file>
# Stop the build if a file is missing or if the two files have different
# extensions (the script finds the pair by the same file name).
add_pair() {
  local name="$1" light="$2" dark="$3"
  test -s "${light}"
  test -s "${dark}"
  test "${light##*.}" = "${dark##*.}"
  ln -s "${light}" "${wallpaper_dir}/light/${name}.${light##*.}"
  ln -s "${dark}" "${wallpaper_dir}/dark/${name}.${dark##*.}"
}

# Fedora Workstation: <name>_light.webp and <name>_dark.webp
for light in "${backgrounds}"/fedora-workstation/*_light.*; do
  base="${light##*/}"
  base="${base%_light.*}"
  add_pair "fedora-workstation-${base}" "${light}" "${light/_light./_dark.}"
done

# Fedora release defaults: day and night
add_pair f43 "${backgrounds}/f43/default/f43-01-day.jxl" "${backgrounds}/f43/default/f43-01-night.jxl"
add_pair f44 "${backgrounds}/f44/default/f44-01-day.jxl" "${backgrounds}/f44/default/f44-01-night.jxl"
add_pair f45 "${backgrounds}/f45/default/f45-01-day.jxl" "${backgrounds}/f45/default/f45-01-night.jxl"

# Waves: four times of day. Use noon for light and night for dark. Waves (calm
# blue light) is the default wallpaper, because it matches the name: yutori
# (space) and ao (blue).
add_pair waves "${backgrounds}/waves/waves-wide-1-noon.png" "${backgrounds}/waves/waves-wide-3-night.png"

# GNOME: <name>-l.<ext> and <name>-d.<ext>. The picker does not list SVG files
# (src/shell/wallpaper/panel/wallpaper_scanner.cpp), so skip them.
for light in "${backgrounds}"/gnome/*-l.*; do
  if [[ "${light}" == *.svg ]]; then
    continue
  fi
  base="${light##*/}"
  base="${base%-l.*}"
  add_pair "gnome-${base}" "${light}" "${light%-l.*}-d.${light##*.}"
done

# 32 pairs in December 2026. Stop the build if a package lost many images.
pair_count="$(find "${wallpaper_dir}/light" -type l | wc -l)"
echo "Wallpaper pairs: ${pair_count}"
test "${pair_count}" -ge 27

echo "::endgroup::"

echo "::group:: Logo 青 in the greeter"

# The greeter loads a fixed noctalia.svg file. No setting can change it, so
# copy our logo over the file of the package. Each build installs the package
# again, then this step runs again. "mise run assets" makes greeter-logo.svg.
# The control-center button of the bar uses logo.svg through a setting
# (custom/usr/share/yutoriao/etc/xdg/noctalia/20-bar.toml).
# The noctalia.svg of the shell stays: the shell uses it for its settings app
# (launcher and window icon) and for the setup wizard.
# Stop the build if the package moves its logo, so that this step is not
# silently without effect.
greeter_logo=/usr/share/noctalia-greeter/assets/noctalia.svg
test -f "${greeter_logo}"
cp /usr/share/yutoriao/greeter-logo.svg "${greeter_logo}"

echo "::endgroup::"

echo "::group:: Boot graphic (Plymouth theme yutoriao)"

# 10-overlay.sh copied yutoriao.plymouth and watermark.png. The theme uses the
# spinner images of Fedora (plymouth-theme-spinner, in base-atomic). Copy them
# here, so that each build gets the current images and no Fedora file changes.
# The watermarks of the spinner theme stay out. Ours is watermark.png.
# 80-initramfs.sh puts the default theme into the initramfs.
spinner_dir=/usr/share/plymouth/themes/spinner
theme_dir=/usr/share/plymouth/themes/yutoriao
for image in "${spinner_dir}"/*.png; do
  if [[ "${image}" == *watermark.png ]]; then
    continue
  fi
  cp "${image}" "${theme_dir}/"
done
# two-step needs these images. Stop the build if the spinner theme changed.
for image in animation-0001.png throbber-0001.png entry.png bullet.png lock.png watermark.png; do
  test -s "${theme_dir}/${image}"
done
# Without -R, the command does not build the initramfs (80-initramfs.sh does).
plymouth-set-default-theme yutoriao

echo "::endgroup::"

echo "::group:: Enable desktop services"

systemctl enable greetd
systemctl enable yutoriao-flatpak-gtk-theme.service
systemctl enable tuned.service
systemctl enable tuned-ppd.service
systemctl --global enable app-com.mitchellh.ghostty.service
# The login keyring unlocks with the login password:
#   - The PAM file of greetd (/usr/lib/pam.d/greetd) gives the password to
#     pam_gnome_keyring.so, from gnome-keyring-pam. On Fedora Workstation, GDM
#     pulls in that package. The PAM file skips a missing module without an error.
#   - The module sends the password to the daemon over the control socket.
#     Without the socket, the daemon starts later without the password and
#     makes a keyring with a separate password.
systemctl --global enable gnome-keyring-daemon.socket
# Weekly cleanup of the Nix store (yutoriao nix-setup). Without the store
# folder, the service does not start.
systemctl --global enable yutoriao-nix-gc.timer

echo "::endgroup::"
