# yutoriao - System Commands

This directory contains the [just](https://github.com/casey/just) recipes of the `yutoriao`
command. Users run `yutoriao` to see the commands, and `yutoriao <command>` to run one.

## How It Works

1. **Build:** `build/10-overlay.sh` puts all `.just` files of this directory, in name order,
   into one file: `/usr/share/yutoriao/just/yutoriao.just`.
2. **Command:** `/usr/bin/yutoriao` (from `custom/usr/bin/`) runs `just` with this file.
3. **Tab completion:** bash, fish and zsh complete the recipe names. The completion files are in
   `custom/usr/share/`.

YutoriAo does not use `ujust` and the recipes of projectbluefin/common. `build/05-common.sh`
removes them. Some recipes (`update`, `bios`, `logs-this-boot`, `logs-last-boot`,
`check-local-overrides` and `toggle-tpm2`) were copied one time from common. When Renovate
updates common, compare these recipes with the new upstream files.

## Files

```
custom/just/
├── README.md            # This file
├── 00-main.just         # The default recipe (the list). Must stay first.
├── custom-apps.just     # Brewfiles and Flatpaks
├── custom-security.just # Fingerprint, FIDO2 keys and disk unlock
├── custom-system.just   # Updates, firmware, logs, dev groups and maintenance
└── nix.just             # Nix packages from a distrobox (/usr/libexec/yutoriao-nix)
```

All files go into one file, so each recipe name can be used only one time. `mise run lint`
merges the files in the same way and finds a name that is used two times.

## Add a Command

```just
# Brief description: yutoriao shows this text in the list
[group('System')]
command-name:
    #!/usr/bin/bash
    set -euo pipefail
    # Commands go here
```

- Put the description on the line directly before the recipe (or before its attributes).
- Use a group: `Apps`, `Maintenance`, `Nix`, `Security` or `System`.
- Use lowercase names with hyphens and a verb prefix: `install-`, `configure-`, `setup-`,
  `remove-`, `toggle-`, `check-`.
- Use a bash shebang for scripts with more than one line.
- Use `gum` for prompts (`gum confirm`, `gum choose`). The image has `gum`, `fzf` and `jq`.
- Use `sudo` only for the commands that need root.

## Package Installation

Do not install packages with dnf5 or rpm in a recipe. The image is immutable. Packages go into
the [build scripts](../../build/README.md). At runtime, use:

- **Brewfiles:** add a recipe for a Brewfile in [`custom/brew/`](../brew/)
- **Flatpak:** for GUI applications
- **Nix:** `yutoriao nix-install` (packages from nixpkgs, in the distrobox `nix`)
- **Containers:** toolbox or distrobox for development environments

## Test Your Commands

1. Run `mise run lint`. It checks the format of each file and parses the merged file.
2. Build the image and start the test VM: `mise run vm:start` (see
   [Development](../../README.md#development)).
3. In the VM, run `yutoriao your-command`.

You can also test one file directly:

```bash
just --justfile custom/just/custom-apps.just --list
```

## Resources

- [Just Manual](https://just.systems/man/en/)
- [gum Documentation](https://github.com/charmbracelet/gum)
