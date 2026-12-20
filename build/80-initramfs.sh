#!/usr/bin/env bash

###############################################################################
# Initramfs
###############################################################################
# Build the initramfs of the image kernel again. On a bootc system, the
# initramfs is part of the image, so a dracut config file has no effect until
# the build runs dracut.
#
# The YutoriAo dracut config adds the modules for TPM2 and FIDO2 disk unlock:
# custom/usr/lib/dracut/dracut.conf.d/90-yutoriao-luks.conf
#
# The plymouth dracut module adds the default boot graphic (20-desktop.sh).
#
# The dracut options are the same as in Bluefin:
#   --no-hostonly   include the modules for all hardware, not only the build host
#   --reproducible  the same input gives the same file
#   --add ostree    the module that mounts the ostree deployment at boot
###############################################################################

set -euo pipefail

echo "::group:: Build the initramfs"

# The image must have exactly one kernel.
mapfile -t kernels < <(rpm -q kernel-core --queryformat '%{VERSION}-%{RELEASE}.%{ARCH}\n')
if [[ "${#kernels[@]}" -ne 1 ]]; then
  echo "::error::Expected one kernel, found ${#kernels[@]}: ${kernels[*]}" >&2
  exit 1
fi
kver="${kernels[0]}"
initramfs="/usr/lib/modules/${kver}/initramfs.img"

# /root is a link to var/roothome. systemd-tmpfiles creates /var/roothome at
# boot, but not in the container build. Without it, dracut cannot copy /root.
created_roothome=false
if [[ ! -d /var/roothome ]]; then
  mkdir /var/roothome
  created_roothome=true
fi

# dracut does not stop on errors in single files. Remove the old initramfs, so
# that the check that follows fails if dracut did not write a new one.
rm -f "${initramfs}"

# Do not copy extended attributes (SELinux labels) into the initramfs. The
# container build cannot set them.
export DRACUT_NO_XATTR=1
dracut \
  --no-hostonly \
  --kver "${kver}" \
  --reproducible \
  --zstd \
  --add ostree \
  --force \
  "${initramfs}"
chmod 0600 "${initramfs}"

if [[ "${created_roothome}" == true ]]; then
  rmdir /var/roothome
fi

echo "::endgroup::"

echo "::group:: Make sure that the unlock modules are in the initramfs"
if [[ ! -s "${initramfs}" ]]; then
  echo "::error::dracut did not write ${initramfs}" >&2
  exit 1
fi
modules="$(lsinitrd --mod "${initramfs}")"
for module in fido2 tpm2-tss pkcs11 pcsc; do
  if ! grep -qx "${module}" <<<"${modules}"; then
    echo "::error::dracut module ${module} is not in ${initramfs}" >&2
    exit 1
  fi
  echo "Found: ${module}"
done
echo "::endgroup::"

echo "::group:: Make sure that the boot graphic is in the initramfs"
# 20-desktop.sh sets the Plymouth theme yutoriao as the default.
watermark="usr/share/plymouth/themes/yutoriao/watermark.png"
contents="$(lsinitrd "${initramfs}")"
if ! grep -q "${watermark}$" <<<"${contents}"; then
  echo "::error::${watermark} is not in ${initramfs}" >&2
  exit 1
fi
echo "Found: ${watermark}"
echo "::endgroup::"
