#!/usr/bin/bash
set -euo pipefail

###############################################################################
# COPR Helper Functions
###############################################################################
# Install packages from a COPR repository with a pinned GPG key. The repository
# is added only for one dnf5 command (--repofrompath), so no repository file
# stays in the image.
#
# COPR makes one key for each project. The key comes only from the COPR server,
# so there is no second source. The pin is "trust on first use": it stops the
# build if the key changes later. Keys checked in December 2026:
#   scottames/ghostty  2DEF B319 CCC3 F393 B6DA EAB2 97C8 3CA0 FEB5 DAFB (expires 2030-05-15)
#   ublue-os/packages  AB46 7077 9555 9437 99BE 7ED9 16BC 8535 A444 A78A (expires 2030-02-22)
# If the build stops here, get the new key from
# https://download.copr.fedorainfracloud.org/results/<owner>/<project>/pubkey.gpg,
# check it, and replace the file in build/keys/ and the checksum below.
###############################################################################

declare -A COPR_KEY_SHA256=(
  ["scottames/ghostty"]="fecf0df022cfc6c5b15e781bcc0e1d19c8a09229bf8ecd7616b5e2eff0f1993c"
  ["ublue-os/packages"]="7b99cbb651db0c0acd02bdf612c0b213ffc994718216348cfe226d7860e1c3b6"
)

copr_install_isolated() {
  local copr_name="$1"
  shift
  local packages=("$@")

  if [[ ${#packages[@]} -eq 0 ]]; then
    echo "ERROR: No packages specified for copr_install_isolated"
    return 1
  fi

  local key_sha256="${COPR_KEY_SHA256[${copr_name}]:-}"
  if [[ -z "${key_sha256}" ]]; then
    echo "ERROR: No pinned key for COPR ${copr_name}. Add it to build/keys/ and COPR_KEY_SHA256."
    return 1
  fi

  local key="/ctx/build/keys/copr-${copr_name//\//-}.gpg"
  local repo_id="copr-${copr_name//\//-}"
  local baseurl="https://download.copr.fedorainfracloud.org/results/${copr_name}/fedora-\$releasever-\$basearch/"

  echo "Installing ${packages[*]} from COPR ${copr_name} (pinned key)"

  echo "${key_sha256}  ${key}" | sha256sum --check
  dnf5 -y install \
    --repofrompath "${repo_id},${baseurl}" \
    --setopt="${repo_id}.gpgcheck=1" \
    --setopt="${repo_id}.gpgkey=file://${key}" \
    "${packages[@]}"

  echo "Installed ${packages[*]} from ${copr_name}"
}
