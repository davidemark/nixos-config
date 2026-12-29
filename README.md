# nixos-config

One [Nix flake](https://nixos.wiki/wiki/Flakes) for every machine I run: laptops, desktops, a mini PC and a thin client. All of them are on NixOS unstable, with [home-manager](https://github.com/nix-community/home-manager) built in as a NixOS module, so a single `nixos-rebuild switch` updates both the system and the user environment.

The rule of the repo: what two machines share lives once, in a module; what differs is an option or a few lines in the host folder.

- [Hosts](#hosts)
- [Quick start](#quick-start)
- [What you get](#what-you-get)
- [Key bindings](#key-bindings)
- [Commands](#commands)
- [Repository layout](#repository-layout)
- [Add a host](#add-a-host)
- [Public repo checks](#public-repo-checks)

## Hosts

| Host | Machine | Role |
|---|---|---|
| `t480` | ThinkPad T480 | main laptop: development and some gaming, battery care, idle suspend on battery |
| `master` | desktop with an NVIDIA RTX 4070 and an ultrawide monitor | main desktop and gaming, local LLMs |
| `soyo` | SOYO M5 mini PC (Ryzen 3 4300U, 16 GB) | small desktop for development, games and local LLMs; any screen but the BenQ monitor gets scale 1.25 at login; also the build machine for the `hp` |
| `s720` | Fujitsu Futro S720 thin client (2 cores, 4 GB) | light desktop: terminal, Neovim, VS Code, Wake-on-LAN |
| `hp` | HP Pavilion x2 Detachable (Atom x5-Z8300, 2 GB of RAM) | secondary laptop and tablet, kept lean: no VS Code, no Telegram; starts muted like the `t480`; on-screen keyboard; on Tailscale; built on another PC, see [below](#build-the-hp-from-another-pc) |
| `d3d3` | Dell OptiPlex 790 USFF | desktop, not installed yet: its `hardware-configuration.nix` is still missing |

## Quick start

On the machine itself:

```bash
git clone https://github.com/davidemark/nixos-config ~/repositories/nixos-config
cd ~/repositories/nixos-config
sudo nixos-rebuild switch --flake .#<host>        # e.g. .#t480
```

After the first switch every host has the alias `build-<host>` (for example `build-t480`), which runs the same command from any folder. To update an existing machine: `git pull`, then `build-<host>`.

To check that a configuration evaluates without building or applying it:

```bash
nix eval --raw .#nixosConfigurations.<host>.config.system.build.toplevel.drvPath
```

To move to newer packages: `nix flake update`, rebuild, and commit `flake.lock`.

A machine with little memory (the `hp`) should not build its own system: see the next section.

### Build the hp from another PC

The `hp` has 2 GB of RAM and a rebuild on it already failed for lack of memory. Evaluate and build on a stronger PC with Nix (the `soyo`), then copy the result:

```bash
build-for hp       # on the build PC: git pull, then builds the system of the hp into ~/hp-system
apply-from soyo    # on the hp: copies it from the soyo and prepares the next boot
```

`apply-from` asks before copying and before the reboot. It refuses a system built for another host and checks the free space. The copy runs as root with `--no-check-sigs`, because the built path is not signed. When it is done, remove `~/hp-system` on the build PC and run `nix-clean`.

For a quick check without building anything, `nix eval` as shown above is enough.

Kernel parameters of the `hp`: `intel_idle.max_cstate=1` and `processor.max_cstate=1`. The machine freezes now and then, also during boot, and the deep C-states of the Cherry Trail Atom are a known cause. This is an attempt, not a confirmed fix: it costs some power and heat.

Writes to the 29 GB eMMC are kept low, and the system stays on it: weekly `fstrim`, a journal capped at 100 MB that is still persistent (the logs of the previous boot are what explains a freeze), and `noatime` on the root. There is no swap file, no `/tmp` on tmpfs and no longer `commit=` on purpose.

### On-screen keyboard and microphone keys (hp)

`modules/home/on-screen-keyboard.nix` runs [wvkbd](https://github.com/jjsullivan5196/wvkbd) (mobile layout) on request through the `on-screen-keyboard` command: `on-screen-keyboard show|hide|toggle|size|status`.

niri shows it when the keyboard is detached (the tablet-mode switch) and hides it when the keyboard is attached. `size` switches between a tall and a low keyboard. wvkbd cannot resize while it runs, so the script restarts it. The heights are set at the top of `scripts/home/on-screen-keyboard.sh`. There is no edge swipe and no long press, on purpose.

With `Shift` held, the hp keyboard sends `F6`, `F7` and `F8` instead of the XF86 audio keys, so the shared microphone bindings do not fire there. The hp has its own: `Shift+F6` mutes the microphone, `Shift+F7` lowers it and `Shift+F8` raises it (tested on the hp).

## What you get

- **Desktop**: [niri](https://github.com/YaLTeR/niri), a scrollable-tiling Wayland compositor, with [waybar](https://github.com/Alexays/Waybar), `mako` notifications, the `fuzzel` launcher, the `foot` terminal and a GTK theme, all in the Catppuccin Frappe palette. Waybar is off at login and toggles with `Mod+C`.
- **Lock and idle**: the screen locks after 3 minutes and the monitors turn off after 4. Every PC also shows a `cmatrix` screensaver after 2 minutes (`my.idle.screensaver = false` turns it off). A playing video or a call keeps the screen on, and the screen always locks before sleep. The `t480` also suspends after 5 minutes idle, only on battery.
- **Audio**: PipeWire. The mute state is set at every login (the `t480` starts muted).
- **Development**: Go, JDK 25 with Maven, Node.js, Python, Neovim configured through [nixvim](https://github.com/nix-community/nixvim), VS Code with one shared list of extensions, Podman with Docker compatibility.
- **C**: on every PC, `modules/home/c-dev.nix` adds `gcc`, `gnumake`, `gdb`, `pkg-config` and `bear` (for `compile_commands.json`: `bear -- make`). It also adds clangd as the C language server in Neovim. clangd comes from `clang-tools` (about 2 GiB) and is on by default. A host turns it off with `my.c.clangd = false`. `Space d g` starts `Termdebug`, gdb inside Neovim. Treesitter already has the C grammar.
- **Gaming**: Steam, gamescope, gamemode, MangoHud, Lutris, Heroic and OpenMW. `master` uses the proprietary NVIDIA driver and the CachyOS kernel.
- **Local LLMs**: Ollama listening on localhost only; models are pulled by hand.
- **SSH**: one list of public keys shared by all PCs, and the same host aliases everywhere (`<name>` on the home network, `<name>-ts` through Tailscale).
- **Housekeeping**: NetworkManager, weekly garbage collection with 30 days of retention, store optimisation, lowercase home folders.

## Key bindings

`Mod` is the Super key. `Mod+Shift+/` shows the full list on screen.

| Keys | Action |
|---|---|
| `Mod+Return` | terminal |
| `Mod+Space` | application launcher |
| `Mod+B` / `Mod+T` | browser / file manager |
| `Mod+Q` | close the window |
| `Mod+H J K L` | move the focus (add `Shift` to move the window) |
| `Mod+1`…`9` | go to a workspace (add `Shift` to move the column there) |
| `Mod+O` | overview |
| `Mod+F` / `Mod+Shift+F` | maximize the column / full screen |
| `Mod+C` | show or hide waybar |
| `Mod+I` | popup with CPU, memory, disk, battery and temperature |
| `Mod+W` | next wallpaper |
| `Mod+Shift+B` | Bluetooth on or off (hosts with Bluetooth; it is off at boot) |
| `Mod+Escape` | lock the screen |
| `Mod+Y` / `Mod+Shift+Y` | on-screen keyboard: show or hide / tall or low (`hp` only) |
| `Mod+Shift+E` | leave niri |
| `Print` | screenshot |
| volume and mute keys | speakers; `Shift` with them: the microphone (works while locked) |
| `XF86AudioMicMute` | mute the microphone |
| `Shift+F6` / `Shift+F7` / `Shift+F8` | microphone mute / volume down / volume up (`hp` only, where `Shift` turns the volume keys into `F6`-`F8`) |

## Commands

The scripts are plain files in `scripts/home/`, installed in `~/.local/bin` by home-manager.

| Command | What it does |
|---|---|
| `send-to <host> <file-or-folder> [dest]` | copies to another PC with rsync, into `download` unless a destination is given. Tries the home network, then Tailscale. Run it again to resume an interrupted copy |
| `build-for <host>` / `apply-from <builder>` | builds the system of another PC here, then (run on that PC) copies it and prepares the next boot; for PCs too small to build for themselves |
| `nix-clean` | deletes old system generations, keeping the current and the previous one, then collects garbage. `-y` skips the question |
| `wol <name>` | wakes a PC with Wake-on-LAN; `wol -l` lists the names. The list with the hardware addresses is a local file, never committed |
| `on-screen-keyboard show\|hide\|toggle\|size\|status` | on-screen keyboard (`hp` only, see [above](#on-screen-keyboard-and-microphone-keys-hp)) |
| `crc [name]` | attaches to the tmux sessions on my development server |
| `indigo-send <file>` | sends a PDF or an image to my Telegram bot, after a confirmation |
| `kafka-up`, `kafka-ui-up`, `kafka-down` | local Kafka broker with Podman (hosts with the Kafka helpers) |

`send-to`, `crc`, `wol` and `indigo-send` rely on my SSH aliases and servers: change them before using them elsewhere.

## Repository layout

```
flake.nix                      # inputs, and mkHost: one nixosConfiguration per host
hosts/<name>/
  configuration.nix            # system settings of this host
  hardware-configuration.nix   # generated on the machine
  home.nix                     # which home modules it uses, and its my.* options
modules/
  common/                      # system modules
    workstation.nix            # user, lock screen, SSH keys, passwordless poweroff (every host)
    base.nix dev.nix audio.nix fonts.nix portal.nix      # every host
    ssh-keys.nix               # the public keys every PC accepts (SSH takes keys only, no passwords)
    static-network.nix         # fixed LAN address on the wired card (my.staticNetwork.*)
    wake-on-lan.nix            # Wake-on-LAN on the wired card (my.wakeOnLan.*)
    telegram.nix tor-browser.nix steam.nix gaming.nix    # optional
    bluetooth.nix nvidia.nix ollama.nix                  # optional
    remote-shutdown-key.nix indigo-diagnostics.nix # remote control from my home bot
  home/                        # home-manager modules
    base.nix                   # what every host has: bash, ssh, git, foot, mako, lock, scripts, ...
    niri.nix waybar.nix waybar-style.nix                 # desktop
    neovim.nix c-dev.nix vscode.nix java-lsp.nix kafka-dev.nix   # development
    on-screen-keyboard.nix                               # on-screen keyboard (hp)
scripts/
  home/                        # scripts installed into ~/.local/bin
  check-secrets.sh install-hooks.sh                      # public repo checks
```

Flake inputs: `nixpkgs` (unstable), `home-manager`, `nixvim` and `nix-cachyos-kernel` (used by `master` only).

Differences between hosts are options, not copies:

| Option | Sets |
|---|---|
| `my.niri.*` | screen outputs, touchpad, extra key bindings, startup commands and extra top-level blocks |
| `my.staticNetwork.*`, `my.wakeOnLan.*` | wired interface and fixed address; Wake-on-LAN interface |
| `my.waybar.*` | which modules are shown, network interfaces, temperature sensor |
| `my.idle.screensaver` | the screensaver before the lock (on by default) |
| `my.idle.suspendOnBattery` | suspend when idle on battery |
| `my.audio.startMuted` | start the session muted |
| `my.wallpaper.resolution` | which wallpaper folder to use |
| `my.java.jdtlsXmx` | memory for the Java language server |
| `my.c.clangd` | clangd in Neovim (on by default) |

## Add a host

1. Create `hosts/<name>/` with `configuration.nix`, `home.nix` and a `hardware-configuration.nix` generated on the machine (`nixos-generate-config --show-hardware-config`).
2. In `configuration.nix`, import `workstation.nix`, `base.nix` and the other common modules the host needs, and set `networking.hostName`.
3. In `home.nix`, import `modules/home/base.nix` and `neovim.nix`, plus the optional modules (niri, waybar, VS Code, ...), and set the `my.*` options.
4. Register it in `flake.nix`: `<name> = mkHost "<name>" [ ];`.
5. Add its public SSH key to `modules/common/ssh-keys.nix` BEFORE the first install, because SSH takes keys only. Add its alias to `modules/home/ssh.nix`.

## Public repo checks

This repo is public, so no secrets live in it. A pre-commit hook blocks private keys, tokens, plain-text passwords, Tailscale `100.x` addresses, MAC addresses, Wi-Fi names and personal email addresses in the staged changes, and refuses commits not authored with a GitHub noreply email. Install it once in every clone:

```bash
scripts/install-hooks.sh <id>+<user>@users.noreply.github.com
scripts/check-secrets.sh --all    # audit every tracked file
```

A line that is safe on purpose can carry `secrets-ok` in a comment.

## License

Released under the MIT License. See the LICENSE file.
