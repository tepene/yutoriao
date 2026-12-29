#!/usr/bin/env bash

###############################################################################
# Workarounds
###############################################################################
# - greetd and niri do not read XDG_CONFIG_DIRS. Link their system config
#   locations in /etc to the read-only YutoriAo defaults in /usr.
# - The build empties /var. Check that the greetd home is /var/lib/greetd,
#   which a YutoriAo tmpfiles rule makes at boot.
# - niri-session prints to VT1 after the login. Send its output to the journal.
# - Fedora's grub-boot-success.timer cannot work on bootc. Mask it.
###############################################################################

set -euo pipefail

echo "::group:: Link default configs"

# greetd reads only /etc/greetd
rm -rf /etc/greetd
ln -sf /usr/share/yutoriao/etc/greetd /etc/greetd

# niri reads only /etc/niri as system config
# https://niri-wm.github.io/niri/Integrating-niri.html#configuration
ln -sf /usr/share/yutoriao/etc/xdg/niri /etc/niri

# fastfetch reads ~/.config/fastfetch, then /etc/xdg/fastfetch. The fastfetch
# RPM must not have its own folder there, so stop if it exists.
test ! -e /etc/xdg/fastfetch
ln -s /usr/share/yutoriao/etc/xdg/fastfetch /etc/xdg/fastfetch
fastfetch --config /etc/xdg/fastfetch/config.jsonc --pipe >/dev/null

# Bash reads only /etc/profile.d. The link lets an image update change the file.
ln -sf /usr/share/yutoriao/etc/profile.d/yutoriao-shell.sh /etc/profile.d/yutoriao-shell.sh

# uupd reads /etc/uupd/config.json. The link replaces the file of the uupd RPM
# (18-base.sh) with the YutoriAo config, which also updates the distroboxes.
ln -sf /usr/share/yutoriao/etc/uupd/config.json /etc/uupd/config.json

echo "::endgroup::"

echo "::group:: Check the home directory of the greetd user"
# custom/usr/lib/tmpfiles.d/yutoriao-greetd.conf makes /var/lib/greetd at boot.
# Stop if the greetd package changes the home directory of its user.
grep -Eq '^u[[:space:]]+greetd[[:space:]].*[[:space:]]/var/lib/greetd[[:space:]]*$' /usr/lib/sysusers.d/greetd.conf
echo "::endgroup::"

echo "::group:: Send the niri-session output to the journal"
# greetd connects the session to VT1. niri-session prints a message there
# before niri starts (probably the warning of "systemctl --user
# import-environment"), and it shows for a moment after the login.
# systemd-cat sends stdout and stderr to the journal instead:
#   journalctl -b -t niri-session
# Stop if the niri RPM changes the line.
niri_session_file=/usr/share/wayland-sessions/niri.desktop
grep -qx 'Exec=niri-session' "${niri_session_file}"
sed -i 's|^Exec=niri-session$|Exec=systemd-cat -t niri-session niri-session|' "${niri_session_file}"
grep -qx 'Exec=systemd-cat -t niri-session niri-session' "${niri_session_file}"
test -x /usr/bin/systemd-cat
echo "::endgroup::"

echo "::group:: Mask grub-boot-success.timer"
# Fedora's user timer (grub2-tools) runs "grub2-set-bootflag boot_success"
# 2 minutes after the login. It writes /boot/grub2/grubenv, but bootc mounts
# /boot read-only, so the unit fails at each login with "Read-only file
# system". The flag is also not necessary: the grub.cfg of bootupd always
# shows the menu for 1 second and does not read boot_success.
# The timer is enabled with a static link in /usr/lib, so "disable" does not
# work (https://bugzilla.redhat.com/show_bug.cgi?id=2229703). The mask in
# /etc/systemd/user/ has priority over that link.
systemctl --global mask grub-boot-success.timer
echo "::endgroup::"
