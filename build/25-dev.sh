#!/usr/bin/env bash

###############################################################################
# Developer services
###############################################################################
# Docker CE and libvirt with QEMU. Both need root, so they are in the image.
# Developer tools that do not need root come from Homebrew and Flatpak.
# Weak dependencies are off for the whole build (see Containerfile).
#
# All services are socket-activated: they start on first use only.
###############################################################################

# -x prints each command, which helps to find package problems in the build log.
set -euxo pipefail

echo "::group:: Install Docker CE"

# Docker CE from the upstream repository, as on Bluefin-dx. Podman stays the
# rootless default. Docker is for tools that need it (kind, devcontainers).
#
# The repository is added only for this dnf5 command, with the same baseurl as
# https://download.docker.com/linux/fedora/docker-ce.repo. The build does not
# use that file, so it cannot change gpgcheck or the key. The Docker key is
# pinned in build/keys/docker-ce.gpg, fingerprint
# 060A 61C5 1B55 8A7F 742B 77AA C52F EB6B 621E 9F35. Checked in December 2026:
# the Docker install docs for Fedora give the same fingerprint.
# If Docker changes its key, the build stops. Then check the new key and
# replace the file and the checksum.
docker_key=/ctx/build/keys/docker-ce.gpg
echo "e6c650e0700b1bf4868b693b30761b926844befc8a0acb7ac0dd9b1faf1b7423  ${docker_key}" | sha256sum --check
# shellcheck disable=SC2016 # dnf5 replaces $releasever and $basearch
dnf5 install -y \
  --repofrompath 'docker-ce-stable,https://download.docker.com/linux/fedora/$releasever/$basearch/stable' \
  --setopt=docker-ce-stable.gpgcheck=1 \
  --setopt="docker-ce-stable.gpgkey=file://${docker_key}" \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin \
  docker-ce-rootless-extras

echo "::endgroup::"

echo "::group:: Install libvirt and QEMU"

# The modular libvirt daemons for local VMs only. The meta package
# libvirt-daemon-kvm would also add the storage and network drivers for
# iSCSI, RBD, ZFS and others.
#
# virt-install (virt-install, virt-xml) and virt-manager, as in bluefin-dx.
# The mise tasks vm and iso:vm use them. RPMs, not the Flatpak: the Flatpak
# cannot read files outside the XDG folders, for example an ISO in ~/Code.
# GTK 3 and PyGObject are already in the image (20-desktop.sh), so
# virt-manager adds only gtk-vnc2, spice-gtk3, vte291 and libvirt-glib.
dnf5 install -y \
  virt-install \
  virt-manager \
  libvirt-client \
  libvirt-daemon-config-network \
  libvirt-daemon-driver-network \
  libvirt-daemon-driver-nodedev \
  libvirt-daemon-driver-qemu \
  libvirt-daemon-driver-secret \
  libvirt-daemon-driver-storage-core \
  passt \
  passt-selinux

# QEMU with SPICE, OpenGL and virtio-gpu for 3D desktop guests.
# edk2-ovmf (UEFI) and swtpm (TPM) are for UEFI guests and Windows 11.
# virtiofsd shares host folders with a VM. bcvk (mise run vm) needs it to
# install the image to the VM disk. https://github.com/bootc-dev/bcvk (README)
dnf5 install -y \
  qemu-kvm-core \
  qemu-audio-pipewire \
  qemu-audio-spice \
  qemu-char-spice \
  qemu-device-display-virtio-gpu \
  qemu-device-display-virtio-gpu-gl \
  qemu-device-display-virtio-gpu-pci \
  qemu-device-display-virtio-gpu-pci-gl \
  qemu-device-display-virtio-vga \
  qemu-device-display-virtio-vga-gl \
  qemu-device-usb-redirect \
  qemu-ui-egl-headless \
  qemu-ui-opengl \
  qemu-ui-spice-core \
  edk2-ovmf \
  swtpm \
  swtpm-tools \
  virtiofsd

echo "::endgroup::"

echo "::group:: Enable developer services"

systemctl enable docker.socket

systemctl enable \
  virtqemud.socket \
  virtnetworkd.socket \
  virtstoraged.socket \
  virtnodedevd.socket \
  virtsecretd.socket \
  virtlogd.socket

echo "::endgroup::"
