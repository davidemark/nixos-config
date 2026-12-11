# nixos-config

One [Nix flake](https://nixos.wiki/wiki/Flakes) for every machine I run: laptops, desktops and a thin client, all on NixOS unstable with [home-manager](https://github.com/nix-community/home-manager) built in as a NixOS module, so a single `nixos-rebuild switch` updates the system and the user environment together. Everything that two machines share lives once, in a module; what differs is an option or a small host file.

## Hosts

| Host | Machine | Role |
|---|---|---|
| `t480` | ThinkPad T480 | main laptop: development, TLP and thermald, idle suspend on battery |
| `master` | desktop, NVIDIA RTX 4070, ultrawide monitor | main desktop and gaming; CachyOS kernel |
| `s720` | Fujitsu Futro S720 thin client (2 cores, 4 GB) | light desktop: terminal, Neovim, VS Code, static network and Wake-on-LAN |
| `hp` | laptop | secondary laptop |
| `d3d3` | Dell OptiPlex 790 USFF | desktop, waiting for its `hardware-configuration.nix` (not installed yet) |
| `soyo` | SOYO M5 mini PC (Ryzen 3 4300U, 16 GB) | small desktop for development and games; configuration ready, not installed yet, hardware file is a placeholder |

Every host has `hosts/<name>/configuration.nix` (system), `hardware-configuration.nix` (generated on the machine) and `home.nix` (home-manager).

## Layout

```
flake.nix                 # inputs, and mkHost: one nixosConfiguration per host
hosts/<name>/
  configuration.nix       # system config of this host
  hardware-configuration.nix
  home.nix                # imports the home modules the host uses and sets the my.* options
modules/
  common/                 # system modules
    workstation.nix       # user, swaylock PAM, stateVersion (every host)
    base.nix, dev.nix, audio.nix, fonts.nix, portal.nix   # every host
    telegram.nix          # every host except hp
    steam.nix, gaming.nix # t480, master, soyo
    bluetooth.nix, nvidia.nix, indigo-diag.nix            # only where needed
  home/                   # home-manager modules
    base.nix              # user and the modules every host shares (bash, starship, foot, mako, gtk, lock, ...)
    niri.nix, waybar.nix, waybar-style.nix, neovim.nix, vscode.nix, java-lsp.nix, ...
scripts/
  home/                   # scripts installed into ~/.local/bin by home modules
  check-secrets.sh, install-hooks.sh   # public-repo checks (see below)
```

Flake inputs: `nixpkgs` (unstable), `home-manager`, `nixvim`, and `nix-cachyos-kernel` (used by `master` only).

Per-host differences are options rather than copies: `my.niri.*` (outputs, touchpad, extra key bindings), `my.waybar.*` (which modules and network interfaces), `my.wallpaper.resolution`, `my.java.jdtlsXmx`, `my.idle.suspendOnBattery`, `my.idle.screensaver`, `my.audio.startMuted`.

## What is in it

- **Desktop**: [niri](https://github.com/YaLTeR/niri) (scrollable-tiling Wayland compositor) with its config generated from `niri.nix`, [waybar](https://github.com/Alexays/Waybar), `mako` notifications, `fuzzel` launcher, `foot` terminal and a GTK theme, all in the Catppuccin Frappe palette. Waybar is off at login and toggles with `Mod+C`; the volume shows a slider on hover.
- **Lock and idle**: `swaylock` and `swayidle`. The screen locks after 3 minutes and the monitors turn off after 4. Fixed PCs (`my.idle.screensaver`) also show a `cmatrix` screensaver after 2 minutes, before the lock. With `my.idle.suspendOnBattery` (t480) the machine suspends after 5 minutes, only on battery, never on mains power. Locking also happens before sleep.
- **Audio**: PipeWire with RTKit. A user service sets the mute state of every sink and source at login: unmuted by default, muted with `my.audio.startMuted` (t480).
- **Development**: JDK 25 and Maven, Neovim through nixvim with a Java language server, VS Code with the extensions declared once in `vscode.nix` (every host except `hp`), Kafka helpers, Podman with Docker compatibility.
- **Gaming** (`t480`, `master`, `soyo`): Steam, gamescope, gamemode, MangoHud, Lutris, Heroic and OpenMW. `master` also has the proprietary NVIDIA driver.
- **Apps and extras**: Telegram Desktop on every host except `hp`, Brave, Bluetooth where there is hardware for it.
- **Scripts** (in `scripts/home`): `wol <name>` (Wake-on-LAN, with the list of PCs in a local file that is never committed), `send-to <host> <path>` (resumable copy to another PC, LAN or Tailscale), a wallpaper cycler, a system-info popup on `Mod+I`, a Bluetooth on/off toggle on `Mod+Shift+B`, `nix-clean` to prune old system generations, and the battery-aware suspend helper.
- **Housekeeping**: NetworkManager, Tailscale, weekly garbage collection with 30-day retention, `auto-optimise-store`.

## Build and switch

On the machine itself:

```bash
sudo nixos-rebuild switch --flake .#<host>     # e.g. .#t480
```

Each existing host also has a shell alias, `build-<host>` (for example `build-t480`), that runs the same command against `~/repositories/nixos-config`. To check a configuration without applying it, evaluate it:

```bash
nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.outPath
```

## Add a host

1. Create `hosts/<name>/` with `configuration.nix`, `home.nix` and a `hardware-configuration.nix` generated on the machine (`nixos-generate-config --show-hardware-config`).
2. In `configuration.nix`, import `workstation.nix`, `base.nix` and the other common modules the host needs, and set `networking.hostName`.
3. In `home.nix`, import `modules/home/base.nix` plus the optional home modules (niri, waybar, VS Code, ...) and set the `my.*` options.
4. Register it in `flake.nix`: `<name> = mkHost "<name>" [ ];`.

## Public repo checks

This repo is public, so no secrets live in it. Every clone installs a pre-commit hook that blocks private keys, tokens, plain-text passwords, Tailscale `100.x` addresses, MAC addresses, Wi-Fi names and personal email addresses in the staged diff, and refuses commits that are not authored with the GitHub noreply email.

```bash
scripts/install-hooks.sh <id>+<user>@users.noreply.github.com   # once per clone
scripts/check-secrets.sh --all                                   # audit every tracked file
```

A line that is safe on purpose can carry `secrets-ok` in a comment.

## License

Released under the MIT License. See the LICENSE file.
