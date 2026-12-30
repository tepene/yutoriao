# YutoriAo Commands

The `yutoriao` command runs the system tasks of YutoriAo. Each task is a recipe in
`custom/just/*.just`. The build puts all recipes into one file,
`/usr/share/yutoriao/just/yutoriao.just`.

- Run `yutoriao` without arguments to see the list of commands.
- Type `yutoriao` and press Tab: bash, fish and zsh complete the command names.
- Some commands ask for your password (`sudo`) or ask a question before they change something.

## Maintenance

| Command                      | What it does                                                                                                                                                                               | Use it when                                                                        |
| ---------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------- |
| `yutoriao update`            | Downloads and stages the newest system image (`bootc upgrade`). Then it updates the Flatpaks, Homebrew and distroboxes. It stops if an automatic update runs or if layered packages exist. | You want the updates now and do not want to wait for the automatic update.         |
| `yutoriao upgrade`           | The same as `yutoriao update` (an alias).                                                                                                                                                  | You type `upgrade` from habit.                                                     |
| `yutoriao update-and-reboot` | Runs `yutoriao update`, then asks if it can reboot.                                                                                                                                        | You want to update and start the new image in one step.                            |
| `yutoriao clean-containers`  | Deletes all unused Podman containers, images and volumes (`podman system prune -af`, `podman volume prune -f`).                                                                            | The disk is full of old container images. CAUTION: unused volumes are deleted too. |

## System

| Command                          | What it does                                                                         | Use it when                                                                                       |
| -------------------------------- | ------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------- |
| `yutoriao bios`                  | Asks, then reboots into the BIOS/UEFI settings. It works only on UEFI devices.       | You must change a firmware setting, for example Secure Boot or the boot order.                    |
| `yutoriao logs-this-boot`        | Shows all journal messages of this boot.                                             | Something does not work at this time, and you look for the cause.                                 |
| `yutoriao logs-last-boot`        | Shows all journal messages of the boot before this one.                              | The system crashed or froze, and you look for the cause after the reboot.                         |
| `yutoriao check-local-overrides` | Shows the files in `/etc` that are different from the image (`/usr/etc`).            | You want to know which system settings you changed, or why the system differs from a new install. |
| `yutoriao configure-dev-groups`  | Adds your user to the `docker` and `libvirt` groups. A reboot is necessary after it. | You want to use Docker or virtual machines (libvirt) without `sudo`.                              |
| `yutoriao setup-user-config`     | Copies the YutoriAo user files (`~/.config/niri/config.kdl`, `~/.config/ghostty/config`) to your home. It copies only missing files and never changes a file. | Your user existed before YutoriAo, for example after a rebase from Bluefin. Without these files, niri and Ghostty do not get the Noctalia colors. |

## Apps

| Command                             | What it does                                                                       | Use it when                                                                 |
| ----------------------------------- | ---------------------------------------------------------------------------------- | --------------------------------------------------------------------------- |
| `yutoriao install-default-apps`     | Installs the default CLI tools from the default Brewfile again.                    | The tools from the first login are missing, or you removed some by mistake. |
| `yutoriao install-fonts`            | Installs the fonts from the fonts Brewfile.                                        | You want the additional fonts of YutoriAo.                                  |
| `yutoriao install-all-brew`         | Installs the default Brewfile and the fonts Brewfile.                              | You want all Homebrew packages of YutoriAo in one step.                     |
| `yutoriao install-flatpak <APP_ID>` | Adds Flathub if necessary, then installs the app. Example: `org.gnome.Calculator`. | You want a GUI app from Flathub from the terminal.                          |

## Nix

Nix runs in the distrobox `nix`. The commands, tools, GUI apps and completion work on the host.
The store is in `~/.local/share/yutoriao/nix`. Refer to "Nix Packages" in the README.

| Command                         | What it does                                                                                                          | Use it when                                                                      |
| ------------------------------- | --------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| `yutoriao nix-setup`            | Makes the box `nix` and installs Nix in it. If the box exists, it repairs the box.                                    | You use Nix for the first time, or the box does not work correctly.              |
| `yutoriao nix-install <PKG>...` | Installs packages from nixpkgs. Then it makes the host wrappers. Example: `yutoriao nix-install ripgrep`.             | You want a tool or app that Flatpak, Homebrew and mise do not have.              |
| `yutoriao nix-remove <PKG>...`  | Removes Nix packages and their wrappers.                                                                              | You do not need a Nix package any more.                                          |
| `yutoriao nix-gpu-setup`        | Installs nixGL. The desktop files of Nix GUI apps then start with nixGL.                                              | You use Nix GUI apps. Without nixGL, they do not use the GPU drivers.            |
| `yutoriao nix-upgrade`          | Updates the box and all Nix packages. Then it deletes old profile versions (older than 30 days) and cleans the store. | You want new versions of your Nix packages.                                      |
| `yutoriao nix-sync`             | Makes the host wrappers, desktop files and completion files again.                                                    | A Nix tool is missing on the host. The other Nix commands do this automatically. |
| `yutoriao nix-uninstall`        | Removes the box and all exported files. It asks before it deletes the store.                                          | You do not want Nix any more, or you want to start again with an empty store.    |

The cleanup also runs without a command: each week, `yutoriao-nix-gc.timer` (a systemd user
timer) does the same cleanup as `yutoriao nix-upgrade`. It also deletes `~/.cache/nix` when the
cache is larger than 1 GiB. To see the last run: `journalctl --user -u yutoriao-nix-gc.service`.

The automatic update (uupd) and `yutoriao update` also update the packages in the box. They do not
change the Fedora version of the box. For a new Fedora version and for nixGL, run
`yutoriao nix-upgrade`.

## Security: Login and sudo

The password always works too. The greeter after boot asks only for the password.

| Command                       | What it does                                                                                                     | Use it when                                                                         |
| ----------------------------- | ---------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------- |
| `yutoriao setup-fingerprint`  | Saves a finger if none is saved, tests it, then uses it for `sudo`, `su` and system prompts.                     | Your device has a fingerprint reader, and you want to type the password less often. |
| `yutoriao remove-fingerprint` | Stops the fingerprint for `sudo` and system prompts. It asks if it deletes the saved fingers.                    | You do not want the fingerprint any more.                                           |
| `yutoriao setup-fido2`        | Saves a FIDO2 key (for example a YubiKey) for `sudo`, `su` and system prompts. Run it again to add a second key. | You want to confirm with a key in place of the password.                            |
| `yutoriao remove-fido2`       | Stops the FIDO2 key for `sudo` and system prompts. It asks if it deletes the saved keys.                         | You lost a key, or you do not want this function any more.                          |

## Security: Disk Unlock at Boot

The disk password always stays. If TPM2 and a FIDO2 key are both enrolled, TPM2 comes first.

| Command                        | What it does                                                                                                    | Use it when                                                                                  |
| ------------------------------ | --------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| `yutoriao toggle-tpm2`         | Turns the disk unlock with the TPM of the laptop on or off (`luks-tpm2-autounlock` from projectbluefin/common). | You want the laptop to unlock the disk at boot without the disk password.                    |
| `yutoriao toggle-fido2-unlock` | Adds or removes FIDO2 keys for the disk unlock. You select "Touch only" or "PIN and touch".                     | You want to unlock the disk at boot with a key.                                              |
| `yutoriao add-recovery-key`    | Makes a recovery key for the disk. It shows one time only.                                                      | You set up a new laptop. Keep the key outside the laptop, for example in a password manager. |
| `yutoriao disk-unlock-status`  | Shows the unlock methods of the disk (password, recovery key, TPM2, FIDO2).                                     | You want to make sure that the disk unlock is set up as you expect.                          |
