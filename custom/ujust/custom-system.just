# vim: set ft=make :
#######################
### custom-system.just
#######################
## System commands of YutoriAo. The common recipes of Bluefin and Aurora
## (for example benchmark, update, enroll-secure-boot-key) come from
## projectbluefin/common.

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

# Clean up container images and volumes
[group('Maintenance')]
clean-containers:
    #!/usr/bin/bash
    echo "Cleaning up Podman containers, images, and volumes..."
    podman system prune -af
    podman volume prune -f
    echo "Cleanup complete!"

# Update system and reboot if needed
[group('Maintenance')]
update-and-reboot:
    #!/usr/bin/bash
    echo "Updating system..."
    sudo bootc upgrade
    if gum confirm "Reboot now to apply updates?"; then
        systemctl reboot
    else
        echo "Reboot later to apply updates."
    fi
