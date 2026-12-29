# Build Scripts

The `Containerfile` runs these scripts during the image build. Each script has its own `RUN`
step, so a change in one script does not rebuild the layers of the scripts before it.

| Script                   | Purpose                                                                                                                                                                                                                                                                                          |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `00-image-info.sh`       | Write the YutoriAo identity into `os-release` and `image-info.json`                                                                                                                                                                                                                              |
| `05-common.sh`           | Copy the files in `common-allowlist.txt` from projectbluefin/common. Stop if common has a file that is not in `common-allowlist.txt` or `common-ignore.txt`. Enable the Flatpak, Homebrew and setup services. Runs before the overlay.                                                           |
| `10-overlay.sh`          | Copy the Homebrew integration, `custom/` files, Brewfiles, yutoriao recipes, Flatpak preinstall files and `/etc/skel` files. Enable Homebrew and Podman services.                                                                                                                                |
| `18-base.sh`             | Install the packages that base-main had (yutoriao command tools, uupd, printing GUI, YubiKey tools, fprintd, bolt, fastfetch, ddcutil). Complete the `yutoriao` authselect profile from Fedora's `local` profile and check its checksums. Remove the Firefox RPM. Add Flathub and the sudo path. |
| `20-desktop.sh`          | Install niri, Noctalia, the Noctalia greeter, Ghostty, Nautilus, the power profiles (tuned-ppd) and the VPN plugins. Install starship (Terra). Build nwg-displays from its source. Add the wallpaper pairs for light and dark mode. Set the logo and the boot graphic. Enable the services.      |
| `25-dev.sh`              | Install Docker CE and libvirt with QEMU for local VMs. Enable their sockets.                                                                                                                                                                                                                     |
| `30-workarounds.sh`      | Link `/etc/greetd`, `/etc/niri`, `/etc/xdg/fastfetch` and `/etc/profile.d/yutoriao-shell.sh` to the read-only defaults in `/usr`. Check the greetd home. Send the niri-session output to the journal. Mask `grub-boot-success.timer`, which cannot write to the read-only `/boot`.               |
| `40-signature-policy.sh` | Add the cosign public key and a signature policy, so that installed systems accept only signed YutoriAo images                                                                                                                                                                                   |
| `80-initramfs.sh`        | Build the initramfs again with the dracut config of the image (TPM2 and FIDO2 disk unlock, boot graphic)                                                                                                                                                                                         |
| `90-cleanup.sh`          | Reset build-only dnf options, disable third-party repositories, check the enabled repositories, remove build leftovers                                                                                                                                                                           |
| `copr-helpers.sh`        | Helper: install packages from a COPR with a pinned key, without a repository file                                                                                                                                                                                                                |

## Rules

- Each script starts with `#!/usr/bin/env bash` and `set -euo pipefail`, and must be executable.
- A new script needs its own `RUN` step in the `Containerfile`.
- Weak dependencies are off for the whole build. Add a package explicitly if you need it.
- Disable each third-party repository after its packages are installed. `90-cleanup.sh` stops
  the build if an unexpected repository stays enabled.
- Never install a package with `--nogpgcheck`. Each third-party repository has a pinned GPG key
  in `keys/` (Terra, Docker CE, COPR). The build checks the key file and adds the repository
  only for one `dnf5` command. If a key changes, the build stops.
- The build context is mounted at `/ctx`. The Homebrew integration files are at `/ctx/oci/brew`,
  the common files at `/ctx/oci/common`.
- If a common update adds a file, the build stops. Examine the file. Then add it to
  `common-allowlist.txt` (copy it) or to `common-ignore.txt` (do not copy it).
