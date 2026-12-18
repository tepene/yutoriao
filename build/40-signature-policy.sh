#!/usr/bin/env bash

###############################################################################
# Signature policy
###############################################################################
# Let installed systems verify the cosign signature of YutoriAo images.
# CI signs each image with the cosign key. This script adds the public key and
# a policy entry, so that "bootc switch --enforce-container-sigpolicy" and the
# updates accept only signed YutoriAo images.
#
# policy.json comes from projectbluefin/common (05-common.sh). Its entries for
# ghcr.io/ublue-os and the toolbx images stay unchanged.
###############################################################################

set -euo pipefail

: "${IMAGE_NAME:?IMAGE_NAME must be set}"
: "${IMAGE_VENDOR:?IMAGE_VENDOR must be set}"

IMAGE_REPO="ghcr.io/${IMAGE_VENDOR}/${IMAGE_NAME}"
KEY_PATH="/etc/pki/containers/${IMAGE_NAME}.pub"
POLICY="/etc/containers/policy.json"
REGISTRY_CONFIG="/etc/containers/registries.d/${IMAGE_NAME}.yaml"

echo "::group:: Install the public signing key"
install -D -m 0644 /ctx/cosign.pub "${KEY_PATH}"
echo "::endgroup::"

echo "::group:: Add ${IMAGE_REPO} to ${POLICY}"
if [[ ! -f "${POLICY}" ]]; then
  echo "::error::${POLICY} not found. 05-common.sh should copy it from common." >&2
  exit 1
fi

# Write to a new file and replace the old one. This also breaks a hard link to
# the file in the base image layer.
python3 -I - "${POLICY}" "${IMAGE_REPO}" "${KEY_PATH}" <<'EOF'
import json
import sys

policy_path, image_repo, key_path = sys.argv[1:4]

with open(policy_path, encoding="utf-8") as policy_file:
    policy = json.load(policy_file)

policy.setdefault("transports", {}).setdefault("docker", {})[image_repo] = [
    {
        "type": "sigstoreSigned",
        "keyPath": key_path,
        "signedIdentity": {"type": "matchRepository"},
    }
]

with open(f"{policy_path}.new", "w", encoding="utf-8") as policy_file:
    json.dump(policy, policy_file, indent=2)
    policy_file.write("\n")
EOF
mv "${POLICY}.new" "${POLICY}"
chmod 0644 "${POLICY}"
echo "::endgroup::"

echo "::group:: Look up the signatures as OCI attachments"
# cosign stores the signature next to the image in the registry. Without this
# setting, the container tools do not look for it there.
install -d "$(dirname "${REGISTRY_CONFIG}")"
cat >"${REGISTRY_CONFIG}" <<EOF
docker:
  ${IMAGE_REPO}:
    use-sigstore-attachments: true
EOF
chmod 0644 "${REGISTRY_CONFIG}"
echo "::endgroup::"

echo "::group:: Result"
python3 -I -c 'import json, sys; print(json.dumps(json.load(open(sys.argv[1]))["transports"]["docker"][sys.argv[2]], indent=2))' \
  "${POLICY}" "${IMAGE_REPO}"
cat "${REGISTRY_CONFIG}"
echo "::endgroup::"
