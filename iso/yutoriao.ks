# The kickstart of the YutoriAo installer ISO (mise run iso:build).
#
# Anaconda, the Fedora installer, installs the image from the registry. This
# file has no lines for the disk, the user, the keyboard or the time zone, so
# Anaconda asks for them on its usual screens. The disk preset is in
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

%post --erroronfail
bootc switch --mutate-in-place --enforce-container-sigpolicy --transport registry ghcr.io/tepene/yutoriao:stable
%end
