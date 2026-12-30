# vim: set ft=make :
#######################
### custom-system.just
#######################
## System commands of YutoriAo.
##
## update, bios, logs-this-boot, logs-last-boot and check-local-overrides are
## copied from projectbluefin/common (Apache-2.0), from the files
## system_files/shared/usr/share/ublue-os/just/update.just and default.just.
## The copy was made one time. When Renovate updates common, compare these
## recipes with the new upstream files.

# Update the system image, the Flatpaks, the Homebrew packages and the distroboxes
[group('Maintenance')]
update:
    #!/usr/bin/bash
    if systemctl cat -- uupd.timer &> /dev/null; then
        SERVICE="uupd.service"
    else
        SERVICE="rpm-ostreed-automatic.service"
    fi
    if systemctl is-active --quiet "$SERVICE"; then
        echo "automatic updates are currently running, use \`journalctl -fexu $SERVICE\` to see logs"
        exit 1
    fi
    if rpm-ostree status --booted 2>/dev/null | grep -q "Layered packages:"; then
        echo "Status: Layered Packages Detected"
        echo "Run an \`rpm-ostree reset\` and try again. This removes the Zero Maintenance guarantee, take appropriate precautions!"
        exit 1
    fi
    echo "Starting OS image update (this may take a while as layers download)..."
    # On composefs, bootc upgrade exits 1 when the newest image is already
    # booted or staged ("same fs-verity digest"). Treat only that error as
    # success. Read the error from the stderr of this run, and do not run bootc
    # again: "bootc upgrade --check" can stage when the image is already pulled.
    upgrade_err="$(mktemp)"
    trap 'rm -f "${upgrade_err}"' EXIT
    exec 3>&1
    sudo bootc upgrade 2>&1 1>&3 | tee "${upgrade_err}" >&2
    upgrade_status=${PIPESTATUS[0]}
    if [[ "${upgrade_status}" -ne 0 ]]; then
        if grep -qF "Target image has the same fs-verity digest as the existing" "${upgrade_err}"; then
            echo "System image is already up to date."
        else
            exit "${upgrade_status}"
        fi
    fi
    # Update the system Flatpaks
    if flatpak remotes | grep -q system; then
        flatpak update -y
    fi
    # Update the user Flatpaks
    if flatpak remotes | grep -q user; then
        flatpak update --user -y
    fi
    # Update Homebrew only if the user owns it
    if [[ -O /home/linuxbrew/.linuxbrew/bin/brew ]]; then
        # brew upgrade also runs brew update if necessary
        /home/linuxbrew/.linuxbrew/bin/brew upgrade
    fi
    # Update the packages in all distroboxes of the user, the same as uupd
    if [[ -x /home/linuxbrew/.linuxbrew/bin/distrobox ]]; then
        /home/linuxbrew/.linuxbrew/bin/distrobox upgrade --all
    fi

alias upgrade := update

# Boot into the BIOS/UEFI settings of this device
[group('System')]
bios:
    #!/usr/bin/bash
    if [ ! -d /sys/firmware/efi ]; then
      echo "Rebooting to legacy BIOS from OS is not supported."
      exit 1
    fi

    if gum confirm "Reboot into BIOS?" ; then
      systemctl reboot --firmware-setup
    fi

# Show all messages from this boot
[group('System')]
logs-this-boot:
    sudo journalctl --no-hostname -b 0

# Show all messages from the last boot
[group('System')]
logs-last-boot:
    sudo journalctl --no-hostname -b -1

# Show the files in /etc that are different from the image
[group('System')]
check-local-overrides:
    #!/usr/bin/bash
    RESET="\x1b[0m"
    if [ "${NO_COLOR}" == 1 ]; then
        BLUE_COLOR=""
        GREEN_COLOR=""
        YELLOW_COLOR=""
        RESET=""
        DIFF_COLOR="never"
    else
        DIFF_COLOR="always"
        BLUE_COLOR="${BLUE_COLOR:-\x1b[38;5;117m}"
        GREEN_COLOR="${GREEN_COLOR:-\x1b[38;5;85m}"
        YELLOW_COLOR="${YELLOW_COLOR:-\x1b[93m}"
    fi

    diff -qr \
      --suppress-common-lines \
      --color="${DIFF_COLOR}" \
      --exclude "passwd*" \
      --exclude "group*" \
      --exclude="subgid*" \
      --exclude="subuid*" \
      --exclude="machine-id" \
      --exclude="adjtime" \
      --exclude="fstab" \
      --exclude="system-connections" \
      --exclude="shadow*" \
      --exclude="gshadow*" \
      --exclude="ssh_host*" \
      --exclude="cmdline" \
      --exclude="crypttab" \
      --exclude="hostname" \
      --exclude="localtime" \
      --exclude="locale*" \
      --exclude="*lock" \
      --exclude=".updated" \
      --exclude="*LOCK" \
      --exclude="vconsole*" \
      --exclude="00-keyboard.conf" \
      --exclude="grub" \
      --exclude="system.control*" \
      --exclude="cdi" \
      --exclude="default.target" \
      /usr/etc /etc 2>/dev/null | sed \
          -e '/Binary\ files\ /d ; /Common subdirectories/d' \
          -e "/Files/ s/^/${BLUE_COLOR}&/g" \
          -e "/Files/ s/\$/&${RESET}/g" \
          -e "/Only in/ s/^/${GREEN_COLOR}&/g" \
          -e "/Only in/ s/\$/&${RESET}/g" \
          -e "s/\:.*/${RESET}${YELLOW_COLOR}&${RESET}/g"

# Configure docker and libvirt groups for development
[group('System')]
configure-dev-groups:
    #!/usr/bin/bash
    set -euo pipefail
    user="$(id -un)"

    # systemd-sysusers creates the groups at boot (sysusers.d). Run it again in
    # case the system did not boot since the update.
    for group in docker libvirt; do
        if ! getent group "${group}" > /dev/null; then
            sudo systemd-sysusers
            break
        fi
    done

    echo "Adding ${user} to the docker and libvirt groups..."
    sudo usermod -aG docker,libvirt "${user}"
    # A new login is not enough: apps like Ghostty run as systemd user services
    # and keep the old groups until the user manager restarts.
    echo "Done. Reboot for the change to take effect."

# Copy the YutoriAo user files (niri, Ghostty) to your home if they are missing
[group('System')]
setup-user-config:
    #!/usr/bin/bash
    set -euo pipefail
    # /etc/skel applies only to new users. A user that existed before
    # YutoriAo (for example after a rebase from Bluefin) does not have these
    # files. Without ~/.config/niri/config.kdl, Noctalia cannot add its colors.
    # The recipe copies a file only if it is missing. It never changes a file.
    skel=/usr/share/yutoriao/etc/skel
    copied=0
    while IFS= read -r -d '' src; do
        rel="${src#"${skel}"/}"
        dest="${HOME}/${rel}"
        if [[ -e "${dest}" || -L "${dest}" ]]; then
            echo "Kept:   ~/${rel} (the file exists)"
        else
            install -D -m 0644 "${src}" "${dest}"
            echo "Copied: ~/${rel}"
            copied=1
        fi
    done < <(find "${skel}" -type f -print0 | LC_ALL=C sort -z)

    niri_config="${HOME}/.config/niri/config.kdl"
    if [[ -f "${niri_config}" ]] && ! grep -qF '/etc/niri/config.kdl' "${niri_config}"; then
        echo "Note: ~/.config/niri/config.kdl does not include the YutoriAo settings."
        echo "      To use them, add this line at the top of the file:"
        echo '      include "/etc/niri/config.kdl"'
    fi
    if ((copied)); then
        echo "Done. Log out and log in again, so that Noctalia adds its colors to these files."
    fi

# Clean up container images and volumes
[group('Maintenance')]
clean-containers:
    #!/usr/bin/bash
    echo "Cleaning up Podman containers, images, and volumes..."
    podman system prune -af
    podman volume prune -f
    echo "Cleanup complete!"

# Run update, then reboot if you agree
[group('Maintenance')]
update-and-reboot: update
    #!/usr/bin/bash
    if gum confirm "Reboot now to apply updates?"; then
        systemctl reboot
    else
        echo "Reboot later to apply updates."
    fi
