#!/bin/bash
#
# Build the YutoriAo installer ISO: the Fedora netinstall ISO with
# iso/yutoriao.ks and iso/updates/ added. Anaconda then installs ISO_IMAGE from
# the registry, and asks for the disk, the user and the rest on its screens.
# Adapted from https://github.com/jeremytondo/atelier (linux/scripts/installer).
#
# The Fedora ISO is downloaded one time to output/iso/download/ and checked
# against FEDORA_NETINST_SHA256. mkksiso (from lorax) runs in a Fedora container.
#
#MISE description="Build the installer ISO from the Fedora netinstall ISO"

set -euo pipefail

readonly ISO_DIR="output/iso"
readonly DOWNLOAD_DIR="${ISO_DIR}/download"
readonly OUTPUT="${ISO_DIR}/yutoriao-installer.iso"
readonly KICKSTART_IMAGE="ghcr.io/tepene/yutoriao:stable"
readonly BUILDER_IMAGE="quay.io/fedora/fedora:45"

#######################################
# Write an error message with a time stamp to stderr.
# Arguments:
#   The message.
#######################################
err() {
  echo "[$(date +'%Y-%m-%dT%H:%M:%S%z')]: $*" >&2
}

#######################################
# Download the Fedora netinstall ISO if it is not there, then check it.
# Globals:
#   FEDORA_NETINST_ISO, FEDORA_NETINST_URL, FEDORA_NETINST_SHA256
#######################################
get_fedora_iso() {
  local iso="${DOWNLOAD_DIR}/${FEDORA_NETINST_ISO}"
  mkdir -p "${DOWNLOAD_DIR}"
  if [[ ! -e "${iso}" ]]; then
    echo "==> Download ${FEDORA_NETINST_ISO}"
    curl -fL --progress-bar -o "${iso}.part" "${FEDORA_NETINST_URL}"
    mv "${iso}.part" "${iso}"
  fi
  echo "==> Check ${FEDORA_NETINST_ISO}"
  if ! printf '%s  %s\n' "${FEDORA_NETINST_SHA256}" "${iso}" \
    | sha256sum --check --strict; then
    err "${iso} does not match FEDORA_NETINST_SHA256. Delete it to download it again."
    exit 1
  fi
}

#######################################
# Write the kickstart with ISO_IMAGE to the work folder.
# Globals:
#   ISO_IMAGE
#######################################
write_kickstart() {
  local work="$1"
  if ! grep -qF "${KICKSTART_IMAGE}" iso/yutoriao.ks; then
    err "iso/yutoriao.ks does not contain ${KICKSTART_IMAGE}."
    exit 1
  fi
  sed "s|${KICKSTART_IMAGE}|${ISO_IMAGE}|g" iso/yutoriao.ks >"${work}/yutoriao.ks"
}

#######################################
# Run mkksiso in a Fedora container. mkksiso builds the EFI boot image of the
# ISO again on a loop device. Rootless podman cannot attach a loop device, so
# the container runs with sudo and --privileged. It only gets the Fedora ISO,
# the kickstart and iso/updates/ (read-only), and output/iso/.
# Globals:
#   FEDORA_NETINST_ISO
#######################################
run_mkksiso() {
  local work="$1"
  # The boot menu starts the install by default, without the media check.
  local -a args=(
    -R 'set default="1"' 'set default="0"'
    -R 'set timeout=60' 'set timeout=10'
    -R 'Install Fedora 45' 'Install YutoriAo'
    -R 'install Fedora 45' 'install YutoriAo'
  )

  echo "==> Run mkksiso"
  # shellcheck disable=SC2016 # The shell in the container expands the script.
  # -v /dev:/dev: --privileged copies the device nodes of the host only when the
  # container starts. losetup makes a new loop device, which then is missing.
  sudo podman run --rm --privileged \
    --security-opt label=disable \
    -v /dev:/dev \
    -v "${PWD}/${DOWNLOAD_DIR}/${FEDORA_NETINST_ISO}:/in/fedora.iso:ro" \
    -v "${work}/yutoriao.ks:/in/ks.cfg:ro" \
    -v "${PWD}/iso/updates:/in/updates:ro" \
    -v "${PWD}/${ISO_DIR}:/out" \
    "${BUILDER_IMAGE}" bash -euo pipefail -c '
      dnf5 -y -q install lorax cpio >/dev/null
      (cd /in/updates && find . -mindepth 1 | cpio --quiet -o -H newc | gzip) >/tmp/updates.img
      mkksiso --ks /in/ks.cfg -u /tmp/updates.img "${@:2}" /in/fedora.iso "/out/$1.part"
      chown "$(stat -c %u:%g /out)" "/out/$1.part"
      mv "/out/$1.part" "/out/$1"
    ' bash "$(basename "${OUTPUT}")" "${args[@]}"
}

main() {
  get_fedora_iso
  # Global, because the EXIT trap runs after main returns.
  WORK_DIR="$(realpath "$(mktemp -d "${ISO_DIR}/work.XXXXXX")")"
  trap 'rm -rf "${WORK_DIR}"' EXIT
  write_kickstart "${WORK_DIR}"
  echo "==> Kickstart:"
  grep -v '^#' "${WORK_DIR}/yutoriao.ks" | sed '/^$/d'
  echo "==> mkksiso needs root for a loop device. sudo can ask for your password."
  run_mkksiso "${WORK_DIR}"
  echo "==> Wrote ${OUTPUT}"
  echo "Start the install VM with: mise run iso:vm"
}

main "$@"
