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
# 90-cleanup.sh also disables docker-ce.repo and checks the enabled repositories.
dnf5 config-manager addrepo \
  --from-repofile=https://download.docker.com/linux/fedora/docker-ce.repo
dnf5 install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin \
  docker-ce-rootless-extras
dnf5 config-manager setopt 'docker-ce-*.enabled=0'

echo "::endgroup::"

echo "::group:: Install libvirt and QEMU"

# The modular libvirt daemons for local VMs only. The meta package
# libvirt-daemon-kvm would also add the storage and network drivers for
# iSCSI, RBD, ZFS and others.
dnf5 install -y \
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
  swtpm-tools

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
