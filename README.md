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
graphics. It uses Universal Blue `base-main` for hardware support, codecs and automatic updates.
It adds niri and Noctalia as a calm tiling desktop.

Applications and developer tools come from Flatpak and Homebrew where possible. The image
contains only what needs root: hardware support, the desktop, Docker and virtualization.

## What Is in the Image

| Area         | Content                                                                                                                         |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------- |
| Base         | [Universal Blue `base-main`](https://github.com/ublue-os/main): Fedora atomic, codecs, firmware, Flathub, automatic updates     |
| Desktop      | [niri](https://github.com/niri-wm/niri) (scrollable tiling) with the [Noctalia](https://github.com/noctalia-dev/noctalia) shell |
| Login        | greetd with [noctalia-greeter](https://github.com/noctalia-dev/noctalia-greeter)                                                |
| Theme        | Colors from the wallpaper, applied to niri, Ghostty, GTK and btop                                                               |
| Privacy      | The shell sends no HTTP requests (`offline_mode = true`)                                                                        |
| Applications | Flatpak (Flathub) and Homebrew                                                                                                  |
| Containers   | Podman and distrobox                                                                                                            |

Planned additions: Docker, and libvirt with QEMU.
