# YutoriAo (ゆとり青) — The Spacious Blue

**YutoriAo** is a custom, immutable [bootc](https://bootc-dev.github.io/bootc/) operating system
image designed for stability, focus, and mental spaciousness. Built upon the robust foundation
of [Universal Blue](https://github.com/ublue-os), it is a curated "branch" of the cloud-native
desktop forest.

> [!CAUTION]
>
> **Early Growth Phase (Alpha)**
>
> YutoriAo is currently in early Alpha. Like a young sprout, it is still establishing its roots.
> Expect frequent changes, potential breaking updates, and unpolished edges. Use in production
> at your own risk.

## The Philosophy

The name **YutoriAo** embodies a Japanese philosophy that defines the soul of this project:

### Yutori (ゆとり)

In Japanese, _Yutori_ (ゆとり) signifies "spaciousness" or "room to breathe" - a state of mental
and temporal slack to navigate life with composure. This image is stripped of digital noise,
providing a desktop environment that feels open, unhurried, and calm.

### Ao (青)

Representing "Blue" (青), this is a tribute to the [Universal Blue](https://github.com/ublue-os)
ecosystem, acknowledging its roots in the Fedora/CentOS community. It inherits the reliability
and modern container-native architecture of its foundation.

> **YutoriAo** = "The Spacious Blue." A sanctuary in the cloud-native forest.

## Goal

YutoriAo is a small, immutable workstation image for Intel and AMD systems with integrated
graphics. It uses the Fedora Atomic Desktops base `base-atomic` and the shared files of
[Project Bluefin](https://github.com/projectbluefin/common) for automatic updates and hardware
support. It adds niri and Noctalia as a calm tiling desktop.

Applications and developer tools come from Flatpak, Homebrew and Nix where possible. The image
contains only what needs root: hardware support, the desktop, Docker and virtualization.

## What Is in the Image

| Area         | Content                                                                                                                                                                                                                          |
| ------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Base         | Fedora Atomic `base-atomic` with [projectbluefin/common](https://github.com/projectbluefin/common): udev rules, Flathub                                                                                                          |
| Updates      | [uupd](https://github.com/ublue-os/uupd): the image, Flatpaks, Homebrew and distroboxes                                                                                                                                          |
| Hardware     | Printing (CUPS), YubiKey, FIDO and smart card keys, ZSA keyboards, Logitech devices (OpenLogi), Thunderbolt docks (bolt), power profiles (tuned-ppd), monitor settings (nwg-displays), brightness of external monitors (ddcutil) |
| Disk unlock  | TPM2, FIDO2 key or recovery key for an encrypted disk (see below)                                                                                                                                                                |
| Sign-in      | Fingerprint and FIDO2 keys for sudo and system prompts, fingerprint for the lock screen (see below)                                                                                                                              |
| Codecs       | Fedora (`ffmpeg-free`). Flatpak apps bring their own codecs.                                                                                                                                                                     |
| Desktop      | [niri](https://github.com/niri-wm/niri) (scrollable tiling) with the [Noctalia](https://github.com/noctalia-dev/noctalia) shell                                                                                                  |
| Shortcuts    | `Super+Shift+/` shows the important keys. `Super+Ctrl+/` searches all keys. Both are also in the app menu (`Super+Space`)                                                                                                        |
| Idle         | Lock after 10 minutes, screens off after 11, suspend after 15 on battery or 60 on power                                                                                                                                          |
| Boot         | Boot graphic with ゆとり青 (Plymouth). Press Esc to see the boot messages.                                                                                                                                                       |
| Login        | greetd with [noctalia-greeter](https://github.com/noctalia-dev/noctalia-greeter), with the logo 青                                                                                                                               |
| Files        | Nautilus, also the file chooser in Flatpak apps                                                                                                                                                                                  |
| Terminal     | Ghostty with the [starship](https://starship.rs) prompt in bash (Pure preset), fastfetch. zoxide (`z`) from Homebrew                                                                                                             |
| VPN          | OpenVPN, OpenConnect (AnyConnect and more), IPsec, L2TP, Fortinet, SSTP, WireGuard. Set up in `nm-connection-editor`                                                                                                             |
| Theme        | Colors from the wallpaper, applied to niri, Ghostty, GTK and btop                                                                                                                                                                |
| Wallpapers   | Fedora and GNOME, each in a light and a dark version. Light mode by default. The wallpaper follows the mode.                                                                                                                     |
| Privacy      | No telemetry. Only official Noctalia plugins, with automatic updates. Offline Mode is a choice in Settings.                                                                                                                      |
| Applications | Flatpak (Flathub), Homebrew and Nix (see below). Firefox is the Flatpak, not the RPM.                                                                                                                                            |
| Backup       | Pika Backup (BorgBackup) for the home folder, to a USB disk or a server                                                                                                                                                          |
| Containers   | Podman, toolbox and Docker CE. distrobox from Homebrew                                                                                                                                                                           |
| VMs          | libvirt with QEMU                                                                                                                                                                                                                |

The `yutoriao` command runs the system tasks of YutoriAo, for example `yutoriao update`. Run
`yutoriao` without arguments to see all commands. Tab completion works in bash, fish and zsh.

## Lock Screen

The lock screen shows the blurred wallpaper with a clock and the date on the first monitor. The
date follows the date format of the system (`LC_TIME`). The built-in laptop screen (`eDP-1`)
gets a compact login box. Other monitors get the default login box of Noctalia.

To change the layout, open Settings → Lock Screen → Toggle Editor. You can move widgets, add
widgets and change the login box on each monitor.

You can also add widgets in a file in `~/.config/noctalia/`. Then also add each widget to
`widget_order` in `[lockscreen_widgets]`, with the widgets of the image. Noctalia ignores
widgets that are not in this list. The editor does this automatically.

At the first start, Noctalia saves the layout in `~/.local/state/noctalia/settings.toml`. Later
image updates do not change a saved layout. To go back to the image layout:

1. Log out.
2. Delete `~/.local/state/noctalia/settings.toml`. This also resets all other changes from the
   Settings window.
3. Log in.

## Nix Packages

Nix gives access to nixpkgs, the largest software repository. Nix runs in a distrobox, so the
image does not change. The `nix` command, the installed tools, the GUI apps and the Tab
completion work on the host.

```bash
yutoriao nix-setup            # one time: make the box "nix"
yutoriao nix-install ripgrep  # install a package, then use "rg" on the host
nix shell nixpkgs#cowsay      # a tool for one session only
yutoriao nix-gpu-setup        # one time, for GUI apps: GPU through nixGL
yutoriao nix-upgrade          # update the box and the packages, clean the store
```

Which source to use:

| Use case                                                     | Source   |
| ------------------------------------------------------------ | -------- |
| Desktop GUI apps                                             | Flatpak  |
| Common CLI tools                                             | Homebrew |
| Language runtimes per project                                | mise     |
| Project environments with system libraries                   | Nix      |
| Tools for one use only, software that the others do not have | Nix      |

How it works:

- The store is in `~/.local/share/yutoriao/nix`. It stays when you make the box again. It can
  use some GB, and Nix can download it again. Exclude this folder from your backup, for example
  in the exclude list of Pika Backup.
- Cleanup: each week, `yutoriao-nix-gc.timer` deletes profile versions older than 30 days and
  the unused store paths. It also deletes the Nix cache (`~/.cache/nix`) when the cache is
  larger than 1 GiB. The timer does not run on battery. If the free disk space drops below 10
  GiB while Nix downloads, Nix deletes unused store paths until 20 GiB are free. Installed
  packages stay. `nix-store --gc --print-roots` shows what keeps paths in the store, for example
  old `result` links of `nix build`.
- `yutoriao nix-sync` writes a wrapper in `~/.local/bin` for each installed tool, a desktop file
  for each GUI app, and the completion files. `yutoriao nix-install`, `nix-remove`,
  `nix-upgrade` and `nix profile add|remove|upgrade` run it automatically.
- In the box, host commands (for example `podman`) work too.
- A shell in the box (for example `nix shell`) has the prompt of the host, with the Nix logo in
  front. If you have your own `~/.config/starship.toml`, the box uses it.
- Each start takes about 0.2 s longer. The first start after a reboot takes some seconds,
  because the box starts.
- GUI apps from nixpkgs do not use the Fedora GPU drivers. `yutoriao nix-gpu-setup` installs
  nixGL, and the desktop files then start the apps with nixGL.

## Hardware Authentication

The fingerprint reader and FIDO2 keys (for example a YubiKey) work for `sudo`, `su` and the
system prompts. The lock screen uses the fingerprint, but not FIDO2 keys. The greeter after boot
asks for the password. Only the password can unlock the keyring: after a fingerprint or FIDO2
login, apps would ask for the keyring password later. The password always works.

| Command                       | What it does                                                     |
| ----------------------------- | ---------------------------------------------------------------- |
| `yutoriao setup-fingerprint`  | Save a finger if none is saved, then use it for sudo and prompts |
| `yutoriao remove-fingerprint` | Stop the fingerprint for sudo and prompts                        |
| `yutoriao setup-fido2`        | Save a FIDO2 key (run it again for a second key)                 |
| `yutoriao remove-fido2`       | Stop the FIDO2 key for sudo and prompts                          |

The commands change the authselect profile from `local` to `yutoriao`. This profile is the same,
but limits the fingerprint and FIDO2 lines to `sudo`, `su` and polkit. authselect keeps a backup
of the old PAM files (`authselect backup-list`).

### Disk Unlock

If you installed with disk encryption (LUKS2), these commands add more ways to unlock the disk
at boot. The disk password always stays.

| Command                        | What it does                                                        |
| ------------------------------ | ------------------------------------------------------------------- |
| `yutoriao toggle-tpm2`         | Unlock with the TPM of the laptop, with or without a PIN            |
| `yutoriao toggle-fido2-unlock` | Unlock with a FIDO2 key: touch only, or PIN and touch               |
| `yutoriao add-recovery-key`    | Make a recovery key. It shows one time. Keep it outside the laptop. |
| `yutoriao disk-unlock-status`  | Show the unlock methods of the disk                                 |

If both TPM2 and a FIDO2 key are enrolled, TPM2 comes first. The TPM refuses the key when the
Secure Boot state changes (PCR 7). Then type the password, and run `yutoriao toggle-tpm2` again.

## Installation

The installer ISO is the Fedora netinstall ISO with a small kickstart
([`iso/yutoriao.ks`](iso/yutoriao.ks)). Anaconda, the Fedora installer, downloads
`ghcr.io/tepene/yutoriao:stable` during the install, so the ISO does not go out of date.
Anaconda asks for the disk, the encryption, the user, the keyboard and the time zone on its
usual screens.

- Automatic partitioning makes the layout of the Fedora Atomic desktops: EFI, an ext4 `/boot`
  and a btrfs root with the subvolumes `root`, `home` and `var`. Select **Custom** for a
  different layout.
- Select **Encrypt my data** for LUKS2. To add encryption later, you must start from a live USB
  stick and use `cryptsetup reencrypt`. After the install, add TPM2, FIDO2 keys and a recovery
  key with the commands in [Disk Unlock](#disk-unlock).
- Each update after the install checks the cosign signature of the image.

| Task                 | What it does                                                              |
| -------------------- | ------------------------------------------------------------------------- |
| `mise run iso:build` | Build `output/iso/yutoriao-installer.iso`                                 |
| `mise run iso:vm`    | Start an install VM (UEFI, Secure Boot, TPM 2.0) with the ISO and open it |
| `mise run iso:ssh`   | Connect to the install VM with SSH (start sshd in the VM first)           |
| `mise run iso:rm`    | Remove the install VM and its disk                                        |

The ISO installs the image from the registry, not your local build. To install a different tag,
set `ISO_IMAGE`, for example `ISO_IMAGE=ghcr.io/tepene/yutoriao:45.20261213 mise run iso:build`.

## Development

The development tools and tasks are in [`.mise/`](.mise/). The test VM uses
[bcvk](https://github.com/bootc-dev/bcvk) and runs in the libvirt session of your user. No step
needs root.

Requirements on the host: [mise](https://mise.jdx.dev/), podman, libvirt, virt-install and
virt-manager.

```bash
mise trust && mise install   # once: install bcvk, shellcheck, shfmt and just
mise run vm                  # build the image, start the test VM, remove old builds
```

| Task                | What it does                                                            |
| ------------------- | ----------------------------------------------------------------------- |
| `mise run build`    | Build the image `localhost/yutoriao:dev` with podman                    |
| `mise run vm:start` | Create the test VM from the local image, with 3D graphics, and open it  |
| `mise run vm:view`  | Open the VM console in virt-manager                                     |
| `mise run vm:ssh`   | Connect to the VM as root                                               |
| `mise run vm:rm`    | Remove the VM and its disk                                              |
| `mise run vm:prune` | Remove unused base disks and old image builds                           |
| `mise run lint`     | Check the shell scripts and the yutoriao recipes                        |
| `mise run fmt`      | Format the task scripts and the yutoriao recipes                        |
| `mise run assets`   | Make the boot graphic and the logo again (after a change to the design) |
| `mise run clean`    | Remove `output/`                                                        |

Log in to the test VM as `test` with the password `test`. To change the VM settings, set the
variables from [`.mise/config.toml`](.mise/config.toml), for example
`VM_MEMORY=8G mise run vm:start`.

The test VM gets the keyboard layout and the locale of the host. To use a different layout, set
`VM_XKB_LAYOUT`, for example `VM_XKB_LAYOUT=us mise run vm:start`.
