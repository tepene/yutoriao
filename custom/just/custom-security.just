# vim: set ft=make :
#########################
### custom-security.just
#########################
## Fingerprint and FIDO2 keys for sudo, su and system prompts. The password
## always works too. The greeter after boot asks only for the password. The
## lock screen reads the fingerprint itself, when one is saved.

# Use the fingerprint reader for sudo and system prompts
[group('Security')]
setup-fingerprint:
    #!/usr/bin/bash
    set -euo pipefail
    user="$(id -un)"
    if ! fprintd-list "${user}" 2>/dev/null | grep -q ' - #'; then
        echo "No fingerprint is saved. Select the finger to save."
        finger="$(gum choose right-index-finger left-index-finger right-middle-finger left-middle-finger right-thumb left-thumb)"
        echo "Touch the sensor again and again, until the enrollment is completed."
        fprintd-enroll -f "${finger}"
    else
        echo "Saved fingerprints:"
        fprintd-list "${user}" | grep ' - #'
    fi
    echo "Touch the sensor to test the fingerprint."
    fprintd-verify
    sudo /usr/libexec/yutoriao-authselect enable with-fingerprint
    echo "Done. Test it in a new terminal with: sudo -k && sudo true"

# Stop the fingerprint for sudo and system prompts
[group('Security')]
remove-fingerprint:
    #!/usr/bin/bash
    set -euo pipefail
    sudo /usr/libexec/yutoriao-authselect disable with-fingerprint
    if gum confirm "Also delete the saved fingerprints? The lock screen then also stops using them."; then
        fprintd-delete "$(id -un)"
    fi

# Use a FIDO2 key (for example a YubiKey) for sudo and system prompts
[group('Security')]
setup-fido2:
    #!/usr/bin/bash
    set -euo pipefail
    # Must be the same origin as in custom/usr/share/authselect/vendor/yutoriao/system-auth.
    origin="pam://yutoriao"
    keys_dir="${HOME}/.config/Yubico"
    keys_file="${keys_dir}/u2f_keys"
    mkdir -p "${keys_dir}"
    echo "Insert the key. Touch it when it blinks. Enter the PIN of the key if it asks for one."
    if [[ -s "${keys_file}" ]]; then
        echo "A key is already saved. Adding one more key..."
        pamu2fcfg -n -o "${origin}" -i "${origin}" >>"${keys_file}"
    else
        pamu2fcfg -o "${origin}" -i "${origin}" >"${keys_file}"
    fi
    chmod 0600 "${keys_file}"
    sudo /usr/libexec/yutoriao-authselect enable with-pam-u2f
    echo "Done. Test it in a new terminal with: sudo -k && sudo true"

# Stop the FIDO2 key for sudo and system prompts
[group('Security')]
remove-fido2:
    #!/usr/bin/bash
    set -euo pipefail
    sudo /usr/libexec/yutoriao-authselect disable with-pam-u2f
    keys_file="${HOME}/.config/Yubico/u2f_keys"
    if [[ -e "${keys_file}" ]] && gum confirm "Also delete the saved keys (${keys_file})?"; then
        rm "${keys_file}"
    fi

## Disk unlock at boot. The disk password always stays. If both TPM2 and a
## FIDO2 key are enrolled, TPM2 comes first, and the key is only a fallback.

## luks-tpm2-autounlock comes from projectbluefin/common.

# Unlock the encrypted disk at boot with the TPM of the laptop
[group('Security')]
toggle-tpm2:
    @/usr/bin/luks-tpm2-autounlock

# Unlock the encrypted disk at boot with a FIDO2 key (for example a YubiKey)
[group('Security')]
toggle-fido2-unlock:
    #!/usr/bin/bash
    set -euo pipefail
    disk="$(/usr/libexec/yutoriao-luks-device)"
    action="$(gum choose --header "FIDO2 disk unlock for ${disk}" Enable Disable)"
    if [[ "${action}" == "Disable" ]]; then
        sudo systemd-cryptenroll --wipe-slot=fido2 "${disk}"
        echo "Done. All FIDO2 keys are removed from the disk. The password still works."
        exit 0
    fi
    mode="$(gum choose --header "What must the key ask for at boot?" "Touch only" "PIN and touch")"
    pin_arg="--fido2-with-client-pin=no"
    if [[ "${mode}" == "PIN and touch" ]]; then
        pin_arg="--fido2-with-client-pin=yes"
    else
        echo "Touch only: a person with your laptop and your key can unlock the disk."
    fi
    while true; do
        echo "Insert the key. Enter the disk password, then the PIN of the key. Touch the key when it blinks."
        sudo systemd-cryptenroll --fido2-device=auto "${pin_arg}" "${disk}"
        gum confirm "Add another key? Remove this key and insert the next key first." || break
    done
    echo "Done. Without the key, the disk password prompt comes at boot."

# Make a recovery key for the encrypted disk. Keep it outside the laptop.
[group('Security')]
add-recovery-key:
    #!/usr/bin/bash
    set -euo pipefail
    disk="$(/usr/libexec/yutoriao-luks-device)"
    echo "The recovery key unlocks ${disk} when the password, the TPM and the keys do not work."
    echo "It shows one time only. Write it down or save it in your password manager, not on this laptop."
    gum confirm "Make a recovery key?" || exit 0
    sudo systemd-cryptenroll --recovery-key "${disk}"

# Show how the encrypted disk can be unlocked (password, recovery, TPM2, FIDO2)
[group('Security')]
disk-unlock-status:
    #!/usr/bin/bash
    set -euo pipefail
    disk="$(/usr/libexec/yutoriao-luks-device)"
    echo "Unlock methods of ${disk}:"
    sudo systemd-cryptenroll "${disk}"
