# The kickstart of the YutoriAo installer ISO (mise run iso:build).
#
# Anaconda, the Fedora installer, installs the image from the registry. This
# file has no lines for the disk, the user or the keyboard, and the timezone
# line has no time zone, so Anaconda asks for them on its usual screens. The disk preset is in
# updates/etc/anaconda/conf.d/90-yutoriao.conf.
#
# ostreecontainer, not the newer bootc command: in Fedora 44, the bootc command
# wrote no /etc/fstab and did not label the home folders for SELinux.
#
# The installer does not know our cosign key, so it cannot check the signature.
# %post writes the signed source into the installed system, without a download.
# All updates after the install check the signature against policy.json
# (build/40-signature-policy.sh).
#
# iso:build replaces the image reference with ISO_IMAGE.

ostreecontainer --url=ghcr.io/tepene/yutoriao:stable --no-signature-verification

# The hardware clock (RTC) keeps UTC. Without a kickstart, Anaconda sets UTC if
# it finds no Windows. With a kickstart, Anaconda does not do this check and
# sets local time. The line has no time zone, so Anaconda still asks for it.
# https://github.com/rhinstaller/anaconda/blob/main/pyanaconda/timezone.py
timezone --utc

%post --erroronfail
bootc switch --mutate-in-place --enforce-container-sigpolicy --transport registry ghcr.io/tepene/yutoriao:stable
%end

# Remove the root line from /etc/fstab. The kernel arguments root= and
# rootflags= already mount the root. With the root line, systemd-remount-fs
# tries to remount the composefs root at each boot and fails. The other lines
# (/boot, /boot/efi, /var, /var/home) stay.
# Fedora 46 makes the same change for bootc installs, so remove this section
# when the ISO uses Fedora 46.
# https://bugzilla.redhat.com/show_bug.cgi?id=2348934
# https://github.com/bootc-dev/bootc/issues/971
%post --erroronfail
awk '$1 ~ /^#/ || $2 != "/"' /etc/fstab >/etc/fstab.new
mv /etc/fstab.new /etc/fstab
restorecon /etc/fstab
cat /etc/fstab
%end
