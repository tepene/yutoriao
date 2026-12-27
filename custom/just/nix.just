# vim: set ft=make :
#############
### nix.just
#############
## Nix packages from a distrobox, usable from the host. The commands, tools,
## GUI apps and completion work on the host. /usr/libexec/yutoriao-nix
## does the work. The store is in ~/.local/share/yutoriao/nix.

# Set up Nix in the distrobox "nix" (run it again to repair the box)
[group('Nix')]
nix-setup:
    /usr/libexec/yutoriao-nix setup

# Install nixGL, so that Nix GUI apps use the GPU
[group('Nix')]
nix-gpu-setup:
    /usr/libexec/yutoriao-nix gpu

# Install packages from nixpkgs (for example: yutoriao nix-install ripgrep)
[group('Nix')]
nix-install +PKGS:
    /usr/libexec/yutoriao-nix install {{ PKGS }}

# Remove Nix packages
[group('Nix')]
nix-remove +PKGS:
    /usr/libexec/yutoriao-nix remove {{ PKGS }}

# Update the box and the Nix packages, then clean the store
[group('Nix')]
nix-upgrade:
    /usr/libexec/yutoriao-nix upgrade

# Make the host wrappers, desktop files and completion files again
[group('Nix')]
nix-sync:
    /usr/libexec/yutoriao-nix sync

# Remove the Nix box and all exports (asks before it deletes the store)
[group('Nix')]
nix-uninstall:
    /usr/libexec/yutoriao-nix uninstall
